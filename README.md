# Test Monitor Script

Этот проект содержит скрипт и systemd-юниты для мониторинга процесса `test-monitoring`.

## Функционал

- Проверка наличия процесса `test-monitoring`
- Отправка HTTPS-запроса на https://test.com/monitoring/test/api
- Логирование перезапуска процесса
- Логирование недоступности сервера мониторинга
- Запуск каждые 60 секунд с помощью systemd timer

## Установка

- git clone https://github.com/USERNAME/test-monitor.git
- cd test-monitor
- sudo bash install.sh
