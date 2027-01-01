#pragma once

#include <QByteArray>
#include <QList>
#include <QObject>
#include <QTimer>
#include <QVariantList>

class QNetworkAccessManager;
class QNetworkReply;

class ProofingDownload final : public QObject
{
    Q_OBJECT
public:
    explicit ProofingDownload(QObject *parent = nullptr, QNetworkAccessManager *network = nullptr);
    ~ProofingDownload() override;

    static QVariantList catalogue();
    static QString installedDirectory(int lcid);
    static QString localeName(int lcid);
    bool busy() const { return lcid_ != 0; }
    void start(int lcid);
    QString remove(int lcid);

signals:
    void finished(const QString &error);

private:
    void next();
    bool readReply(QNetworkReply *reply);
    void complete(QNetworkReply *reply);
    void stopReply();
    void finish(const QString &error = {});

    QNetworkAccessManager *network_;
    QNetworkReply *reply_ = nullptr;
    QTimer timeout_;
    QList<QByteArray> files_;
    int index_ = 0;
    int lcid_ = 0;
};
