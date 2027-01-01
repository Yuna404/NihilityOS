#pragma once

#include <QObject>
#include <QProcess>
#include <QStringList>
#include <QTemporaryDir>
#include <QVariantMap>

// Talks to nihility-install, the only part that works on the computer.
// Outside of the live system this is a demo: the disks are invented and nothing is written.
class Installer : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool demo READ demo CONSTANT)
    Q_PROPERTY(QVariantMap facts READ facts NOTIFY factsChanged)
    Q_PROPERTY(bool detecting READ detecting NOTIFY factsChanged)
    Q_PROPERTY(QVariantMap room READ room NOTIFY roomChanged) // beside the system of the last disk
    Q_PROPERTY(bool looking READ looking NOTIFY roomChanged)
    Q_PROPERTY(bool online READ online NOTIFY onlineChanged)
    Q_PROPERTY(QVariantList keyboards READ keyboards CONSTANT)
    Q_PROPERTY(QStringList timeZones READ timeZones CONSTANT)
    Q_PROPERTY(QString state READ state NOTIFY stateChanged) // idle, running, done, failed
    Q_PROPERTY(QString step READ step NOTIFY stepChanged)
    Q_PROPERTY(QString problem READ problem NOTIFY stateChanged)
    Q_PROPERTY(QStringList warnings READ warnings NOTIFY stateChanged)
    Q_PROPERTY(int progress READ progress NOTIFY progressChanged)
    Q_PROPERTY(bool waiting READ waiting NOTIFY stepChanged) // the connection is gone, the script waits for it
    Q_PROPERTY(double downloadSize READ downloadSize NOTIFY stepChanged)
    Q_PROPERTY(QString unfinished READ unfinished NOTIFY stateChanged) // after a failure: what resume() needs
    Q_PROPERTY(QString cause READ cause NOTIFY stateChanged) // the line of the log that explains the failure
    Q_PROPERTY(QString lastLine READ lastLine NOTIFY lineAdded)

public:
    explicit Installer(QObject *parent = nullptr);
    ~Installer() override;

    bool demo() const { return m_demo; }
    QVariantMap facts() const { return m_facts; }
    bool detecting() const { return m_detecting; }
    QVariantMap room() const { return m_room; }
    bool looking() const { return m_looking; }
    bool online() const { return m_online; }
    QVariantList keyboards() const { return m_keyboards; }
    QStringList timeZones() const { return m_timeZones; }
    QString state() const { return m_state; }
    QString step() const { return m_step; }
    QString problem() const { return m_problem; }
    QStringList warnings() const { return m_warnings; }
    int progress() const { return m_progress; }
    bool waiting() const { return m_waiting; }
    double downloadSize() const { return m_downloadSize; }
    QString unfinished() const { return m_unfinished; }
    QString cause() const { return m_cause; }
    QString lastLine() const { return m_log.isEmpty() ? QString() : m_log.last(); }

    Q_INVOKABLE void detect();
    Q_INVOKABLE void look(const QString &disk);
    Q_INVOKABLE void checkNetwork();
    // The keyboard of the live session, so the password is typed on the right one.
    Q_INVOKABLE void useKeyboard(const QString &layout, const QString &variant);
    Q_INVOKABLE void openPartitionManager();
    Q_INVOKABLE void start(const QVariantMap &answers, const QString &password);
    // Goes on with an installation that was cut, or gives its space back. The disks are read again after "forget".
    Q_INVOKABLE void resume(const QString &id, const QString &password);
    Q_INVOKABLE void forget(const QString &id);
    Q_INVOKABLE void copyReport();
    // The address of a picture: a QR code that opens a new GitHub issue with the problem in it. Nothing is sent from here.
    Q_INVOKABLE QString phoneCode();
    Q_INVOKABLE void backToQuestions();
    Q_INVOKABLE void reboot();
    Q_INVOKABLE QString log() const { return m_log.join(u'\n'); }

signals:
    void factsChanged();
    void roomChanged();
    void onlineChanged();
    void stateChanged();
    void stepChanged();
    void progressChanged();
    void lineAdded(const QString &line);

private:
    void clear();
    void launch(const QStringList &arguments, const QString &password);
    void read(const QString &line);
    void setState(const QString &state);
    void loadKeyboards();
    QProcess *command(QStringList arguments);

    bool m_demo;
    bool m_detecting = false;
    bool m_online = false;
    QVariantMap m_facts;
    QVariantMap m_room;
    bool m_looking = false;
    int m_look = 0;
    QVariantList m_keyboards;
    QStringList m_timeZones;
    QString m_state = QStringLiteral("idle");
    QString m_step;
    QString m_problem;
    QStringList m_warnings;
    QStringList m_log;
    int m_progress = 0;
    bool m_waiting = false;
    double m_downloadSize = 0;
    QString m_unfinished;
    QString m_cause;
    QProcess *m_run = nullptr;
    QTemporaryDir m_folder;
};
