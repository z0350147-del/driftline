import QtCore

// пам'ятає обрану тему між входами. Окремим файлом: без QtCore вікно входу теж має працювати
Settings {
    location: StandardPaths.writableLocation(StandardPaths.GenericConfigLocation) + "/driftline-login.ini"
}
