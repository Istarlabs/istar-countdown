# SPDX-FileCopyrightText: 2026 Pascal Klose
# SPDX-License-Identifier: MIT

# QML modules of an executable go under :/qt/qml, which is where loadFromModule() looks. Without the
# policy they land under :/ and the module is found but empty: 'contains no type named "Main"'.
qt_policy(SET QTP0001 NEW)

qt_add_executable(istar-countdown main.cpp)

qt_add_qml_module(istar-countdown
    URI net.kurokyuu.istarcountdown
    VERSION 1.0
    QML_FILES
        qml/AboutAppPage.qml
        qml/ArcText.qml
        qml/ChristmasTree.qml
        qml/CountdownDialog.qml
        qml/CountdownsPage.qml
        qml/DateField.qml
        qml/EffectPreview.qml
        qml/EffectScene.qml
        qml/Fireworks.qml
        qml/GradientText.qml
        qml/Lights.qml
        qml/lights.js
        qml/Main.qml
        qml/NeonText.qml
        qml/NotificationHint.qml
        qml/Presents.qml
        qml/TimeField.qml
        qml/TimerPage.qml
        qml/WorkTimePage.qml
    SOURCES
        about.h
        countdownmodel.cpp
        countdownmodel.h
        countdowntimer.cpp
        countdowntimer.h
        effect.cpp
        effect.h
        occurrence.cpp
        occurrence.h
        phone.cpp
        phone.h
        worktime.cpp
        worktime.h
)

# Bytecode only: the C++ that qmlcachegen generates otherwise uses Qt's private API, which ties the package
# to one Qt minor version and blocks the system's next Qt update.
set_target_properties(istar-countdown PROPERTIES QT_QMLCACHEGEN_ARGUMENTS "--only-bytecode")

target_compile_definitions(istar-countdown PRIVATE ISTAR_COUNTDOWN_VERSION="${PROJECT_VERSION}")

target_link_libraries(istar-countdown PRIVATE
    Qt6::Quick
    Qt6::QuickControls2
    KF6::CoreAddons
    KF6::ConfigCore
    KF6::I18n
    KF6::I18nQml
    KF6::Kirigami
    Istar::Kirigami
)

# An APK is made from the built library by create-apk, not from an install, and has no menu entry (its
# manifest takes that role). The only install rule left on Android is the icons below.
if(NOT ANDROID)
    target_link_libraries(istar-countdown PRIVATE
        Qt6::DBus
        Qt6::Widgets
        KF6::DBusAddons
        KF6::Notifications
        KF6::StatusNotifierItem
        KF6::WindowSystem
    )

    # Named after KAboutData's component name; without it KNotification::event() shows nothing.
    install(FILES istar-countdown.notifyrc DESTINATION ${KDE_INSTALL_KNOTIFYRCDIR})
    install(TARGETS istar-countdown ${KDE_INSTALL_TARGETS_DEFAULT_ARGS})

    # The full path, not just the name: a session started before ~/.local/bin existed does not have it in
    # its PATH, and a menu entry that cannot find its program is the one failure nobody sees an error for.
    configure_file(net.kurokyuu.istar-countdown.desktop.in
                   ${CMAKE_CURRENT_BINARY_DIR}/net.kurokyuu.istar-countdown.desktop @ONLY)
    install(FILES ${CMAKE_CURRENT_BINARY_DIR}/net.kurokyuu.istar-countdown.desktop DESTINATION ${KDE_INSTALL_APPDIR})
else()
    # Android has no icon theme to look the names in the QML up in; this packs the Breeze icons the app
    # names (Kirigami adds its own) as a theme Kirigami finds, "breeze-internal". Installing it into the
    # staging root is a step of `cpp.py android build`. BREEZEICONS_DIR points at a breeze-icons
    # checkout; without it the macro clones one into the build directory.
    # The first four are the ones the Breeze style draws its spin boxes and arrows with (see
    # qqc2-breeze-style's SpinBoxIndicator); without them the buttons beside the number are empty. Up to the
    # empty line follow the names that dialog buttons, Kirigami Addons' form fields and its About page draw: a
    # name that is not packed is an empty gap, without a message.
    kirigami_package_breeze_icons(ICONS
        arrow-down
        arrow-left
        arrow-right
        arrow-up
        applications-development-symbolic
        clock-symbolic
        code-context-symbolic
        color-picker
        dialog-cancel
        dialog-ok
        document-save
        edit-cut
        edit-paste
        edit-symbolic
        license-symbolic

        appointment-new
        chronometer
        chronometer-pause
        chronometer-reset
        chronometer-start
        document-edit
        edit-delete
        help-about
        list-add
        media-playback-pause
        media-playback-start
        overflow-menu
        view-calendar
        view-calendar-birthday
        view-calendar-day
        view-calendar-month
        view-calendar-week
        window-close
    )

    option(ANDROID_EMULATOR "Draw with OpenGL: the emulator has no Vulkan for an arm64 .apk" OFF)
    if(ANDROID_EMULATOR)
        target_compile_definitions(istar-countdown PRIVATE ISTAR_COUNTDOWN_EMULATOR)
    endif()

    include(ECMAddAndroidApk)
    ecm_add_android_apk(istar-countdown ANDROID_DIR ${CMAKE_SOURCE_DIR}/android)
endif()
