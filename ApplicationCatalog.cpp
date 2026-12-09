#include "ApplicationCatalog.h"

#include <algorithm>
#include <QDir>
#include <QDirIterator>
#include <QFileInfo>
#include <QIcon>
#include <QProcess>
#include <QPixmap>
#include <QRegularExpression>
#include <QSettings>
#include <QStandardPaths>
#include <QBuffer>
#include <QByteArray>
#include <QImage>
#include <QSet>
#include <QUrl>

namespace {
QString categoryLabel(const QStringList &categories)
{
    const QStringList known = {
        QStringLiteral("Development"), QStringLiteral("Education"),
        QStringLiteral("Game"), QStringLiteral("Graphics"),
        QStringLiteral("AudioVideo"), QStringLiteral("Network"),
        QStringLiteral("Office"), QStringLiteral("Science"),
        QStringLiteral("System"), QStringLiteral("Settings"),
        QStringLiteral("Utility")
    };

    for (const QString &candidate : known) {
        if (categories.contains(candidate))
            return candidate;
    }
    return QStringLiteral("Other");
}

QString iconDataUrl(const QString &iconName)
{
    if (iconName.isEmpty())
        return {};

    QIcon icon = iconName.startsWith(QLatin1Char('/'))
        ? QIcon(iconName)
        : QIcon::fromTheme(iconName);

    if (icon.isNull())
        return {};

    const QPixmap pixmap = icon.pixmap(128, 128);
    if (pixmap.isNull())
        return {};

    QByteArray bytes;
    QBuffer buffer(&bytes);
    if (!buffer.open(QIODevice::WriteOnly) || !pixmap.save(&buffer, "PNG"))
        return {};

    return QStringLiteral("data:image/png;base64,") +
           QString::fromLatin1(bytes.toBase64());
}
}

ApplicationCatalog::ApplicationCatalog(QObject *parent)
    : QObject(parent)
{
    refresh();
}

QVariantList ApplicationCatalog::applications() const
{
    return m_applications;
}

void ApplicationCatalog::refresh()
{
    QVariantList found;
    QSet<QString> seenDesktopIds;

    QStringList roots;
    const QString userApplications =
        QDir::homePath() + QStringLiteral("/.local/share/applications");
    roots << userApplications
          << QStringLiteral("/usr/local/share/applications")
          << QStringLiteral("/usr/share/applications");

    for (const QString &root : roots) {
        QDir rootDir(root);
        if (!rootDir.exists())
            continue;

        QDirIterator it(root, QStringList{QStringLiteral("*.desktop")},
                        QDir::Files, QDirIterator::Subdirectories);
        while (it.hasNext()) {
            const QString filePath = it.next();
            const QString desktopId = rootDir.relativeFilePath(filePath);

            if (seenDesktopIds.contains(desktopId))
                continue;
            seenDesktopIds.insert(desktopId);

            QSettings desktop(filePath, QSettings::IniFormat);
            desktop.beginGroup(QStringLiteral("Desktop Entry"));

            const QString type = desktop.value(QStringLiteral("Type"),
                                                QStringLiteral("Application")).toString();
            const bool hidden = desktop.value(QStringLiteral("Hidden"), false).toBool();
            const bool noDisplay = desktop.value(QStringLiteral("NoDisplay"), false).toBool();
            const QString name = desktop.value(QStringLiteral("Name")).toString().trimmed();
            const QString execLine = desktop.value(QStringLiteral("Exec")).toString().trimmed();
            const QString tryExec = desktop.value(QStringLiteral("TryExec")).toString().trimmed();
            const QString iconName = desktop.value(QStringLiteral("Icon")).toString();
            const QString comment = desktop.value(QStringLiteral("Comment")).toString();
            const QString genericName = desktop.value(QStringLiteral("GenericName")).toString();
            const QStringList categories =
                desktop.value(QStringLiteral("Categories")).toString()
                    .split(QLatin1Char(';'), Qt::SkipEmptyParts);
            const bool terminal = desktop.value(QStringLiteral("Terminal"), false).toBool();
            desktop.endGroup();

            if (type != QStringLiteral("Application") || hidden || noDisplay ||
                name.isEmpty() || execLine.isEmpty())
                continue;

            if (!tryExec.isEmpty() &&
                !QFileInfo(tryExec).isExecutable() &&
                QStandardPaths::findExecutable(tryExec).isEmpty())
                continue;

            QVariantMap app;
            app.insert(QStringLiteral("desktopId"), desktopId);
            app.insert(QStringLiteral("name"), name);
            app.insert(QStringLiteral("genericName"), genericName);
            app.insert(QStringLiteral("comment"), comment);
            app.insert(QStringLiteral("categories"), categories);
            app.insert(QStringLiteral("category"), categoryLabel(categories));
            app.insert(QStringLiteral("icon"), iconName);
            app.insert(QStringLiteral("iconData"), iconDataUrl(iconName));
            app.insert(QStringLiteral("exec"), execLine);
            app.insert(QStringLiteral("terminal"), terminal);
            app.insert(QStringLiteral("source"), filePath);
            found.append(app);
        }
    }

    std::sort(found.begin(), found.end(), [](const QVariant &a, const QVariant &b) {
        return a.toMap().value(QStringLiteral("name")).toString().localeAwareCompare(
                   b.toMap().value(QStringLiteral("name")).toString()) < 0;
    });

    m_applications = found;
    emit applicationsChanged();
}

bool ApplicationCatalog::launch(int index) const
{
    if (index < 0 || index >= m_applications.size())
        return false;

    const QVariantMap app = m_applications.at(index).toMap();
    QString command = app.value(QStringLiteral("exec")).toString();

    // Desktop Entry field codes are launch-time placeholders, not shell arguments.
    command.replace(QRegularExpression(QStringLiteral("%[fFuUdDnNickvm]")), QString());
    command.replace(QStringLiteral("%%"), QStringLiteral("%"));
    const QStringList parts = QProcess::splitCommand(command);
    if (parts.isEmpty())
        return false;

    const QString program = parts.first();
    QStringList arguments = parts.mid(1);
    return QProcess::startDetached(program, arguments, QDir::homePath());
}
