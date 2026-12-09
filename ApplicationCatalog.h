#pragma once

#include <QObject>
#include <QVariantList>

class ApplicationCatalog final : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QVariantList applications READ applications NOTIFY applicationsChanged)

public:
    explicit ApplicationCatalog(QObject *parent = nullptr);

    QVariantList applications() const;

    Q_INVOKABLE bool launch(int index) const;
    Q_INVOKABLE void refresh();

signals:
    void applicationsChanged();

private:
    QVariantList m_applications;
};
