[![AETHER · Genesis — играть в браузере](docs/case/media/cover.png)](https://nomadmisha.github.io/aether-genesis/)

<h1 align="center">AETHER · Genesis</h1>
<p align="center">
  <strong><a href="https://nomadmisha.github.io/aether-genesis/">Играть в браузере</a></strong>　 · 　<a href="https://nomadmisha.github.io/aether-genesis/case/">Интерактивный кейс</a>　 · 　<a href="https://github.com/NomadMisha/aether-genesis/releases/download/v0.3.0/AETHER-Genesis-0.3.0.apk">Скачать APK</a>　 · 　<a href="README.en.md">English</a>
</p>

Горизонтальная игра «три в ряд» для Android и браузера. Каждый из шести камней узнаётся по форме и звучит по-своему. С каждой новой волной каскада мелодия поднимается выше.

[![Игровое поле первого уровня. Открыть видеозапись](docs/case/media/board.png)](https://nomadmisha.github.io/aether-genesis/case/#film)

**[Запустить самолётик](https://nomadmisha.github.io/aether-genesis/?flight=1)** · [Посмотреть 8 секунд игры](https://nomadmisha.github.io/aether-genesis/case/#flight)

Сдвиньте выделенный рубин вниз, затем самолётик вверх. Четыре одинаковых камня в квадрате 2×2 складываются в самолётик своего цвета. При взлёте он задевает четыре соседние клетки и летит к одному камню того же цвета. Тренировка не меняет сохранённую партию. Тестовый APK AETHER Flight устанавливается рядом с версией 0.2.0 и хранит свой прогресс.

**Первый ход.** В третьем ряду найдите синюю каплю между двумя изумрудами. Сдвиньте её вниз. За один ход вы соберёте семь капель и получите комету. На сенсорном экране можно провести пальцем или коснуться двух соседних камней по очереди.

На iPad откройте [игру](https://nomadmisha.github.io/aether-genesis/) в Safari и поверните экран горизонтально. Для Android 7.0 и выше доступна [тестовая сборка 0.3.0](https://github.com/NomadMisha/aether-genesis/releases/tag/v0.3.0). Браузер и приложение сохраняют прогресс отдельно. Интерфейс игры на русском языке.

## Дизайн поля

На первом уровне на экране одновременно видны 112 камней. Чтобы взгляд мог следить за падением, счётчик ходов и цели вынесены влево, четыре артефакта — вправо. Удержание пальца на поле после выбора артефакта показывает, какие клетки он заденет.

Художественное направление проекта — **Celestial Minimalism**. Небо остаётся тёмным, тонкие штрихи тёплого золота обозначают управление. Насыщенный цвет, преломление света и яркие блики сосредоточены в самих камнях.

<p align="center">
  <a href="https://nomadmisha.github.io/aether-genesis/case/#stones"><img src="production/finished/Ignis.png" width="15%" alt="Рубин"><img src="production/finished/Terra.png" width="15%" alt="Изумруд"><img src="production/finished/Aqua.png" width="15%" alt="Капля"><img src="production/finished/Solaris.png" width="15%" alt="Солнце"><img src="production/finished/Aether.png" width="15%" alt="Аметист"><img src="production/finished/Luna.png" width="15%" alt="Луна"></a>
</p>

**Материал.** В [студии Blender](production/AETHER.blend) огранённый рубин, капля с пузырьками и перламутровая луна освещены одной системой отражателей. Cycles рассчитывает свет заранее. В игре Godot рисует камни из общего атласа.

**Движение.** В обычном режиме обмен занимает 158 мс. Время падения зависит от расстояния. Перед остановкой камень чуть сжимается, а на недопустимый ход отвечает возвратом. Ход при этом сохраняется.

**Звук.** У шести камней разные обертоны и время затухания. В [интерактивном кейсе](https://nomadmisha.github.io/aether-genesis/case/#stones) можно сыграть свою последовательность и сравнить тембры.

## Что внутри

| Раздел | Содержание |
| --- | --- |
| [game](game/) | Проект Godot 4.8, GDScript, интерфейс, графика, музыка и пресеты Android и Web |
| [production](production/) | Сцена Cycles, мастер-рендеры, исходники знака и артефактов, синтез звука, сборка |
| [docs](docs/) | Браузерная сборка WebAssembly и [страница кейса](docs/case/) |
| [qa](qa/) | Снимки экрана, журнал проверки и записи решений первых 120 уровней |
| [Техническое руководство](DEVELOPMENT.md) | Правила, пересборка, тесты, ограничения версии |

## Запуск и проверка

Откройте [game/project.godot](game/project.godot) в Godot 4.8 и нажмите F5. Для запуска готовой веб-версии из корня репозитория достаточно Python 3.

```sh
python3 -m http.server 8000 --bind 127.0.0.1 --directory docs
```

Игра откроется по адресу `http://127.0.0.1:8000/`, кейс — по адресу `http://127.0.0.1:8000/case/`.

Первые 120 уровней пройдены автотестом за 1 158 действий. Подпись APK проверена. Тесты пройдены в Godot на игровых ресурсах из APK. Запуск версии 0.3.0 на Android и сложность для игроков ещё нужно проверить.

[Godot и сторонние компоненты](game/NOTICE.txt) · [Manrope](game/fonts/OFL.txt)
