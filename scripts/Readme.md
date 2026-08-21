
Запустите с правами root, указав интерфейс, IP и FQDN.

Пример для Master:

bash
sudo ./setup_network.sh --interface ens192 --ip 10.10.45.10 --hostname master.rvisiontest.net
Пример для Worker:

bash
sudo ./setup_network.sh --interface ens192 --ip 10.10.45.11 --hostname worker.rvisiontest.net
Пример для DB:

bash
sudo ./setup_network.sh --interface ens192 --ip 10.10.45.12 --hostname db.rvisiontest.net
Если не указывать аргументы, скрипт запросит их интерактивно.

После выполнения проверьте:

hostname -f должен показывать правильный FQDN.

nslookup $(hostname -f) должен возвращать ваш IP.

Пинг шлюза должен быть успешным.

Перезагрузите ВМ (рекомендуется), чтобы все изменения окончательно применились



Временное решение (если pfSense не хочет сохранять)
Пока вы разбираетесь с DNS, вы можете добавить запись в файл /etc/hosts на каждой ВМ, чтобы они видели друг друга по именам. Это не заменит полноценный DNS для внешних клиентов, но для установки кластера этого достаточно.

На каждой ВМ выполните:

bash
echo "10.10.45.10    master.rvisiontest.net master" >> /etc/hosts
echo "10.10.45.11    worker.rvisiontest.net worker" >> /etc/hosts
echo "10.10.45.12    db.rvisiontest.net db" >> /etc/hosts
Тогда ping master.rvisiontest.net будет работать даже без pfSense.

echo "nameserver 10.10.45.1" > /etc/resolv.conf
(Но учтите, что при перезагрузке этот файл может перезаписаться, так что лучше править в настройках интерфейса, как мы уже сделали.)
