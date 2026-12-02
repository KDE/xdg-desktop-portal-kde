/*
 * SPDX-FileCopyrightText: 2026 David Edmundson <davidedmundson@kde.org>
 * SPDX-License-Identifier: LGPL-2.0-or-later
 */

#pragma once

#include <QDBusArgument>
#include <QMetaType>
#include <QString>

struct LogoutInhibition {
    QString appId;
    QString window;
    QString reason;
};

inline QDBusArgument &operator<<(QDBusArgument &argument, const LogoutInhibition &inhibition)
{
    argument.beginStructure();
    argument << inhibition.appId << inhibition.window << inhibition.reason;
    argument.endStructure();
    return argument;
}

inline const QDBusArgument &operator>>(const QDBusArgument &argument, LogoutInhibition &inhibition)
{
    argument.beginStructure();
    argument >> inhibition.appId >> inhibition.window >> inhibition.reason;
    argument.endStructure();
    return argument;
}

Q_DECLARE_METATYPE(LogoutInhibition)
