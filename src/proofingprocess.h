#pragma once

#include <QObject>
#include <QProcess>
#include <QString>
#include <QTimer>

class ProofingProcess final : public QObject
{
    Q_OBJECT
public:
    explicit ProofingProcess(QString executable, QObject *parent = nullptr);
    ~ProofingProcess() override;
    bool busy() const { return active_; }
    void start(int lcid);

signals:
    void busyChanged();
    void finished(const QString &error);

private:
    void finish(const QString &error);
    const QString executable_;
    QProcess process_;
    QTimer timeout_;
    bool active_ = false;
    bool timedOut_ = false;
};
