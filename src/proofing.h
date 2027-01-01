#pragma once

#include <QList>
#include <QNetworkAccessManager>
#include <QObject>
#include <QVariantList>

class ProofingDownload final : public QObject
{
    Q_OBJECT
public:
    explicit ProofingDownload(QObject *parent = nullptr) : QObject(parent) {}
    static QVariantList catalogue();
    static QString installedDirectory(int lcid);
    static QString localeName(int lcid);
    bool busy() const { return lcid_ != 0; }
    void start(int lcid);

signals:
    void finished(bool success);

private:
    void next();
    void finish(bool success);
    QNetworkAccessManager network_;
    QList<QByteArray> files_;
    int index_ = 0;
    int lcid_ = 0;
};
