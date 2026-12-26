// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get crashReports => 'Отправлять отчёты о сбоях';

  @override
  String get crashReportsHint =>
      'Отправлять в Google Firebase сохранённые и новые отчёты, модель телефона и версию Android. Отключение вступит в силу после перезапуска.';

  @override
  String get crashReportsFailed =>
      'Не удалось изменить настройку отправки отчётов';

  @override
  String get dtcClearing => 'Стираем коды…';

  @override
  String get dtcClearFailed => 'Сброс не подтверждён. Прочитайте коды ещё раз.';

  @override
  String get dtcClearTitle => 'Стереть сохранённые коды?';

  @override
  String get dtcClearBody =>
      'Это сбросит диагностические данные автомобиля. После сброса ReDrive заново прочитает коды.';

  @override
  String get dtcScan => 'Прочитать коды';

  @override
  String get dtcRescan => 'Повторить';

  @override
  String get dtcStored => 'Сохранённые коды';

  @override
  String get dtcPending => 'Ожидающие';

  @override
  String get dtcPermanent => 'Постоянные';

  @override
  String get dtcConfirmed => 'Подтверждённые';

  @override
  String get dtcIdle => 'Можно начать чтение';

  @override
  String get dtcLoading => 'Читаем коды…';

  @override
  String get dtcEmpty => 'Ошибок нет';

  @override
  String get dtcFailure => 'Не удалось прочитать коды';

  @override
  String get dtcUnsupported => 'Протокол не поддерживается';

  @override
  String get dtcClear => 'Стереть коды';

  @override
  String get dtcConnectTitle => 'Подключите адаптер';

  @override
  String get dtcConnectBody =>
      'Вставьте ELM327 в разъём OBD под рулём и включите зажигание.';

  @override
  String get dtcScanTitle => 'Проверьте машину';

  @override
  String get dtcScanBody =>
      'Адаптер подключён. Чтение займёт несколько секунд, двигатель можно не заводить.';

  @override
  String get dtcKeepIgnition => 'Не выключайте зажигание';

  @override
  String dtcCheckedAt(String time) {
    return 'Проверено в $time';
  }

  @override
  String dtcCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n ошибки',
      many: '$n ошибок',
      few: '$n ошибки',
      one: '$n ошибка',
    );
    return '$_temp0';
  }

  @override
  String get dtcAllGood => 'Блок не хранит кодов ошибок';

  @override
  String get home => 'Главная';

  @override
  String get dashboard => 'Приборы';

  @override
  String get connection => 'Подключение';

  @override
  String get garage => 'Гараж';

  @override
  String get dtc => 'Ошибки';

  @override
  String get speed => 'Скорость';

  @override
  String get rpm => 'Обороты';

  @override
  String get coolantTemp => 'Темп.';

  @override
  String get voltage => 'Напряж.';

  @override
  String get preparing => 'Подготовка к подключению...';

  @override
  String get connectingEcu => 'Подключение к ЭБУ...';

  @override
  String get initializing => 'Настройка ELM327...';

  @override
  String get connected => 'Подключено';

  @override
  String get recovering => 'Восстановление связи...';

  @override
  String get connectionError => 'Ошибка подключения';

  @override
  String get cancel => 'Отмена';

  @override
  String get settings => 'Настройки';

  @override
  String get bluetooth => 'Bluetooth';

  @override
  String get wifi => 'Wi-Fi';

  @override
  String get usb => 'USB';

  @override
  String get usbDeveloping => 'Подключение по USB в разработке';

  @override
  String get bluetoothConnection => 'Подключение по Bluetooth';

  @override
  String get bluetoothDescription =>
      'Подключите адаптер OBD2, чтобы видеть\nданные автомобиля в реальном времени.';

  @override
  String get wifiConnection => 'Подключение по Wi-Fi';

  @override
  String get wifiDescription =>
      'Подключитесь к Wi-Fi сети адаптера,\nзатем введите его адрес.';

  @override
  String get ipAddress => 'IP-адрес';

  @override
  String get port => 'Порт';

  @override
  String get disconnect => 'Отключить';

  @override
  String get notConnected => 'Не подключено';

  @override
  String connectingTo(String target) {
    return 'Подключение к $target...';
  }

  @override
  String connectedTo(String target) {
    return 'Подключено к $target';
  }

  @override
  String get invalidAddress => 'Введите корректный IP-адрес и порт';

  @override
  String adapterNotResponding(String target) {
    return 'Нет ответа от $target';
  }

  @override
  String get startScanning => 'Начать поиск';

  @override
  String get scanning => 'Поиск...';

  @override
  String get scanningComplete => 'Поиск завершён';

  @override
  String get searchingAdapter => 'Ищем ваш адаптер...';

  @override
  String devicesFound(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Найдено $n устройства',
      many: 'Найдено $n устройств',
      few: 'Найдено $n устройства',
      one: 'Найдено $n устройство',
    );
    return '$_temp0';
  }

  @override
  String get permissionTitle => 'Нужен доступ к Bluetooth';

  @override
  String get permissionDescription =>
      'Доступ к Bluetooth запрещён навсегда. Включите его в настройках приложения.';

  @override
  String get openSettings => 'Открыть настройки';

  @override
  String get garageTitle => 'Мой гараж';

  @override
  String get garageDescription => 'Здесь появятся ваши автомобили';

  @override
  String get noVehicles => 'Нет автомобилей';

  @override
  String get addFirstVehicle => 'Добавьте свой первый\nавтомобиль';

  @override
  String get addVehicle => 'Добавить автомобиль';

  @override
  String get vehicleConnected => 'Автомобиль подключён';

  @override
  String get connect => 'Подключить';

  @override
  String get disconnectDemo => 'Отключить';

  @override
  String get viewDemo => 'Посмотреть демо';

  @override
  String get connectAdapterFirst =>
      'Сначала подключите адаптер Bluetooth, Wi-Fi или USB';

  @override
  String get ecuFailed => 'Не удалось подключиться к ЭБУ';

  @override
  String get disconnectEcuFirst => 'Сначала отключитесь от ЭБУ';

  @override
  String get bannerRestoring => 'Восстановление связи';

  @override
  String get bannerReconnecting => 'Переподключение';

  @override
  String get reconnectWait => 'Переподключение, подождите';

  @override
  String get connectionLost => 'Связь потеряна. Подключитесь снова';

  @override
  String get logTitle => 'Журнал диагностики';

  @override
  String get logSubtitle => 'Команды адаптера, ответы и ошибки';

  @override
  String get logRecord => 'Записывать журнал';

  @override
  String get logRecordOff => 'Запись выключена, новые события не сохраняются';

  @override
  String get logKeepLast => 'Хранить последние';

  @override
  String get logOpen => 'Открыть журнал';

  @override
  String get logScreenTitle => 'Журнал';

  @override
  String get logPause => 'Пауза';

  @override
  String get logResume => 'Продолжить';

  @override
  String get logPaused => 'Пауза';

  @override
  String get logToBottom => 'К последним';

  @override
  String logNewLines(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n новой строки',
      many: '$n новых строк',
      few: '$n новые строки',
      one: '$n новая строка',
    );
    return '$_temp0';
  }

  @override
  String get logOnlyProblems => 'Только проблемы';

  @override
  String get logEmpty => 'В журнале пока пусто';

  @override
  String get logCopy => 'Копировать';

  @override
  String get logCopied => 'Скопировано';

  @override
  String get logShare => 'Поделиться';

  @override
  String get logClear => 'Очистить';

  @override
  String get logCleared => 'Очищено';

  @override
  String get settingsDiagnostics => 'Диагностика';

  @override
  String logLinesOption(int n) {
    final intl.NumberFormat nNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String nString = nNumberFormat.format(n);

    return '$nString строк';
  }

  @override
  String get logClearTitle => 'Очистить журнал?';

  @override
  String get logClearMessage => 'Все сохранённые строки будут удалены.';
}
