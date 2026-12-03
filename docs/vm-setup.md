# Пред-тест на VM в Yandex Cloud — чек-лист

Личный пилот. Никому не показываем до результата. GitHub — песочница;
официальная версия поставки — в GitLab ТПК (требование регламента).

## 1. Создание ВМ (консоль или CLI)

- Образ: **Ubuntu 24.04 LTS** (соответствует поддерживаемым ОС из руководства 2.1.2)
- Ресурсы: **2 vCPU / 8 ГБ ОЗУ / 50 ГБ диск** (минимум по руководству 2.1.2:
TMS 8 ГБ ОЗУ + 50 ГБ диск; БД на время теста — на той же ВМ, уточнение
сайзинга БД — отдельной ВМ при необходимости)
- Сеть: публичный IP (эфемерный — дешевле)
- Группа безопасности (security group): входящие **22 (SSH), 5000 (TMS web),
4020 (ServiceWebHostTMS)** — всё остальное закрыто
- SSH-ключ: свой публичный ключ, вход только по ключу

CLI (пример):

```bash
yc compute instance create \
  --name tms-pretest \
  --zone ru-central1-a \
  --network-interface subnet-name=default-ru-central1-a,nat-ip-version=ipv4 \
  --platform standard-v3 --cores 2 --memory 8 --disk-size 50 \
  --create-boot-disk image-folder-id=standard-images,image-family=ubuntu-2404-lts \
  --ssh-key ~/.ssh/id_ed25519.pub
```

## 2. Подготовка ВМ (один раз)

```bash
ssh ubuntu@<IP>
sudo apt update && sudo apt install -y git curl ansible docker.io
sudo usermod -aG docker ubuntu   # docker без sudo (перелогиниться)
```

## 3. Дисциплина снимков

- **Снимок (snapshot) диска перед каждой сменой варианта развёртывания**
(нативный → контейнерный и обратно). Откат = восстановление из снимка,
это тоже часть замеров.
- В консоли: Диски → Снимки → «Создать снимок».

## 4. Порядок прогона и замеры

Зафиксировать время (сек) каждого шага в docs/timings.md:

**Вариант A — нативный:**

1. install.sh (установка + health-check)
2. rollback.sh (откат + health-check)

**Вариант B — контейнерный (Docker + Ansible):**

1. `ansible-playbook -i inventory/local.ini site.yml --tags install`
2. `ansible-playbook -i inventory/local.ini site.yml --tags start`
3. `ansible-playbook -i inventory/local.ini rollback.yml --tags rollback`

Дополнительно фиксировать:

- вывод `ansible-playbook ... --list-tags` (артефакт для раздела 5.5 регламента)
- CPU/RAM в момент развёртывания: метрики ВМ в консоли Yandex Cloud
- размер занятого диска до/после каждого варианта

## 5. Завершение — ОБЯЗАТЕЛЬНО

- Перенести все замеры в docs/timings.md и docs/comparison.md
- **Остановить или удалить ВМ** (удаление дешевле; снимки тоже удалить,
если результаты зафиксированы)
- Проверить: `yc compute instance list` — ВМ не должна крутиться без дела

## 6. Красные линии (повторяем)

- Никаких корпоративных артефактов на GitHub: TMS.BKP, реальные appsettings.json,
connection.json, szk.xml, сертификаты, лицензии — всё это в .gitignore
- ВМ с публичным IP — только с закрытой группой безопасности и ключевым доступом
- Доступ к ВМ — только с вашей машины (при необходимости ограничить source IP
в группе безопасности)
