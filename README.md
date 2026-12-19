# ПМ.11, вариант 13 — Магазин танцевальной обуви

База `pm11_v13` хранит каталог обуви, размеры, остатки, клиентов и историю заказов. Цена покупки хранится в строке заказа и сохраняется при изменении текущей цены модели.

## Развёртывание

Запустите MySQL в XAMPP. Откройте PowerShell в корне проекта, где находятся папки `sql` и `data`. В примере указан стандартный путь к клиенту XAMPP. При другом пути или пользователе MariaDB замените соответствующие значения.

```powershell
$client = 'C:\xampp\mysql\bin\mysql.exe'
$database = 'pm11_v13'
& $client -u root -e "CREATE DATABASE $database CHARACTER SET utf8mb4 COLLATE utf8mb4_bin;"
if ($LASTEXITCODE -ne 0) { throw 'Не удалось создать пустую базу' }

foreach ($file in '01_schema.sql', '02_staging.sql', '02_load_csv.sql', '03_import.sql') {
    Get-Content -Raw -Encoding UTF8 (Join-Path 'sql' $file) |
        & $client -u root --local-infile=1 --default-character-set=utf8mb4 $database
    if ($LASTEXITCODE -ne 0) { throw "Ошибка выполнения $file" }
}

& $client -u root --default-character-set=utf8mb4 $database -e 'CALL import_checked();'
if ($LASTEXITCODE -ne 0) { throw 'Импорт отклонён. Проверьте таблицу import_issue' }
Get-Content -Raw -Encoding UTF8 'sql/04_queries.sql' |
    & $client -u root --default-character-set=utf8mb4 --table $database
```

Для контрольного развёртывания используйте свободное имя, например `pm11_restore_v13`. Выполняйте `02_load_csv.sql` один раз в пустом промежуточном слое. При отказе импорта проверьте `import_issue`, исправьте причину в промежуточных таблицах и повторите только `CALL import_checked();`.

## Контрольные значения

| Показатель | Значение |
| --- | ---: |
| Товары | 5 |
| Размеры | 2 |
| Позиции остатков | 10 |
| Клиенты | 2 |
| Заказы / строки заказов | 1 / 1 |
| Сумма остатков | 19 |
| Историческая сумма | 113.00 |
| Отклонённые строки после принятого импорта | 0 |

ER-диаграмма находится в [er/ER.pdf](er/ER.pdf), журналы и контрольные значения — в [checks](checks).
