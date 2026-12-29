# 1. Создание инфраструктуры в Yandex Cloud с помощью Terraform

Подготовлены манифесты Terraform ([ресурсы](terraform/main.tf), [переменные](terraform/variables.tf), [версии](terraform/versions.tf)) для создания управляющего и рабочего узлов в разных подсетях. Настроены правила доступа по SSH и к приложению, добавлена [генерация inventory для Ansible](terraform/outputs.tf).

![alt text](assets/REPORT/1798507226747_image.png)

Сначала создал план:

![alt text](assets/REPORT/1798507348605_image.png)

Проверил вывод и выполнил его. Создалось все, что хотели: сеть, две подсети, группа безопасности, две ВМ и локальный inventory. 

![alt text](assets/REPORT/1798507507793_image.png)

И это видно в том числе на сайте yandex cloud на странице iac-cluster:

![alt text](assets/REPORT/1798507658711_image.png)


# 2. Подготовка узлов через Ansible

Запустил плейбук [prepare.yml](ansible/prepare.yml), который подготовил ВМ к установке k8s - обновил пакеты, установил докер, создал пользователей admin и develop, добавил их в группу docker для работы без sudo, добавил директории .ssh и скопировал мой публичный ключ в authorized_keys каждого пользователя. Установил cri-dockerd чтобы k8s мог управлять контейнерами через докер. В начале подготовки запускается [check.yml](ansible/check.yml), который ждёт подключения к узлам и завершения cloud-init. 

![alt text](assets/REPORT/1798508425943_image.png)
![alt text](assets/REPORT/1798508448624_image.png)


# 3. Кластер Kubernetes

Плейбук [cluster.yml](ansible/cluster.yml) устанавливает Kubernetes, создаёт кластер из двух узлов и настраивает сеть Flannel. На обеих ВМ admin и developer получают права администратора кластера.
- установил k8s на обе ВМ (kubeadm, kubelet, kubectl)
- инициализировал кластер
- установил Flannel - сетевой плагин Kubernetes, обеспечивающий взаимодействие подов между разными узлами
- создал кластер и подключил к нему рабочую ВМ
- с помощью cubectl настроил чтобы с обоих ВМ можно было управлять кластером
- проверил что кластер развернулся

![alt text](assets/REPORT/1798509241872_image.png)
![alt text](assets/REPORT/1798509367322_image.png)

Кластер готов к развертыванию приложения

# 4. Веб-приложение

Написал простейший HTTP-сервер на Python ([main.py](app/main.py)), который слушает 8080 и отдаёт страницу "Hello World".

# 5. Docker-образ

Написал [Dockerfile](app/Dockerfile). Плейбук Ansible [build.yml](ansible/build.yml) собирает образ - копирует файлы на рабочий узел и собирает образ `hello-world:1.0`.

![alt text](assets/REPORT/1798510526184_image.png)


# 6. Развёртывание приложения в Kubernetes

Плейбук [deploy.yml](ansible/deploy.yml) применяет манифест [app.yml](k8s/app.yml). Deployment использует одну реплику, локальный образ hello-world:1.0 и imagePullPolicy: Never. Под размещается на рабочем узле. Service типа NodePort направляет HTTP-запросы с порта 30080 на порт 8080 контейнера.

Схема доступа: `браузер -> http:30080 -> worker -> service NodePort -> 8080 -> pod "hello world"`

![alt text](assets/REPORT/1798510973308_image.png)

Сайт стал доступен на обоих ВМ:

![alt text](assets/REPORT/1798511087023_image.png)

![alt text](assets/REPORT/1798511158435_image.png)

Pod работает на worker, а трафик с другой ВМ перенаправляется на него. Это поведение кластера по умолчанию (Запросы принимаются на всех узлах и перенаправляются к поду)

![alt text](assets/REPORT/1798511585595_image.png)


# 7. Сохранение в Git

Все шаги до этого коммитил в master, которую переименовал в v1. Создал вторую ветку v2. 

![alt text](assets/REPORT/1798512256159_image.png)


# 8. Добавление пользователей и изменение ресурсов

Создал новую конфигурацию. В [конфигурации v2](terraform/variables.tf) управляющему узлу выделено 6 ГБ памяти, рабочему 4 ГБ. На каждом узле по 2 CPU с гарантированной долей 50 %.

Изменил [конфиг Ansible](ansible/group_vars/all.yml) и добавил нового пользователя пользователя tester с теми же правами, что и admin и developer. 

Сначала сгенерировал план изменения:

![alt text](assets/REPORT/1798512470748_image.png)

А потом применил его:

![alt text](assets/REPORT/1798512625924_image.png)

Обновляем пользователей и кластер:

IP выделенных виртуальных машин изменился при обновлении, поэтому пришлось перегенерировать `ansible/inventory.yml` с помощью [Terraform](terraform/outputs.tf). Можно было бы избежать изменения IP, если бы зафиксировал их в yandex cloud. Файл перегенерировался:

![alt text](assets/REPORT/1798513476309_image.png)



# 9. Обновление конфигурации и приложения

Изменил код приложения - теперь оно выводит "Hello Version 2" вместо "Hello World". Поменяли в коде тег 1.0 на 2.0. 

Ansible собирает образ `hello-world:2.0`, а Deployment использует его для обновления страницы до Hello Version 2.

Заново выполнили плейбуки [prepare](ansible/prepare.yml), [cluster](ansible/cluster.yml), [build](ansible/build.yml) и [deploy](ansible/deploy.yml)


# 10. Поднять новую инфраструктуру

Новое приложение развернулось на новом ip

![alt text](assets/REPORT/1798514127569_image.png)

![alt text](assets/REPORT/1798514878519_image.png)


На каждой ВМ под учётной записью tester проверил имя текущего пользователя, просмотр работающих контейнеров Docker и получение списка узлов Kubernetes.

![alt text](assets/REPORT/1798514567186_image.png)


# 11. Сохранить вторую версию проекта в Git


![alt text](assets/REPORT/1798514775227_image.png)

# Почистил всё за собой

terraform -chdir=terraform destroy
