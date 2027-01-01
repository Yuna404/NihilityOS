#include "installer.h"

#include <QClipboard>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QGuiApplication>
#include <QHash>
#include <QJsonDocument>
#include <QJsonObject>
#include <QTextStream>
#include <QTimeZone>
#include <QUrl>
#include <QUrlQuery>
#include <QtEndian>

#include <algorithm>

using namespace Qt::StringLiterals;

Installer::Installer(QObject *parent)
    : QObject(parent)
    , m_demo(!QFileInfo::exists(u"/etc/nihility-live"_s))
{
    for (const QByteArray &id : QTimeZone::availableTimeZoneIds()) {
        // Only the cities: "Europe/Paris", not "EST5EDT", "Etc/GMT+3" or "US/Eastern".
        static const QList<QByteArray> regions { "Africa/", "America/", "Antarctica/", "Arctic/", "Asia/", "Atlantic/", "Australia/", "Europe/", "Indian/", "Pacific/" };
        if (std::any_of(regions.begin(), regions.end(), [&](const QByteArray &region) { return id.startsWith(region); }))
            m_timeZones.append(QString::fromLatin1(id));
    }
    m_timeZones.sort();
    loadKeyboards();
    detect();
    checkNetwork();
}

// Closing the window stops an installation properly: the script unmounts the disk.
Installer::~Installer()
{
    if (!m_run)
        return;
    m_run->disconnect(this);
    m_run->closeWriteChannel();
    m_run->terminate();
    m_run->waitForFinished(5000);
}

// ---- Lists ---- //
// A gettext file: the number of texts, then two tables of (length, place), the English one and the French one.
// gettext itself only follows the language of the session, and the window can change it.
static QHash<QByteArray, QByteArray> readTranslations(const QString &path)
{
    QHash<QByteArray, QByteArray> words;
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly))
        return words;
    const QByteArray data = file.readAll();
    const auto number = [&](qsizetype at) -> quint32 { return at + 4 <= data.size() ? qFromLittleEndian<quint32>(data.constData() + at) : 0; };
    if (number(0) != 0x950412de)
        return words;
    const auto text = [&](qsizetype entry) { return data.mid(number(entry + 4), number(entry)); };
    for (qsizetype i = 0; i < number(8); ++i)
        words.insert(text(number(12) + i * 8), text(number(16) + i * 8));
    return words;
}

// The file of xkeyboard-config: "  fr   French" under "! layout", "  bepo   fr: French (BEPO)" under "! variant".
void Installer::loadKeyboards()
{
    QFile file(qEnvironmentVariable("NIHILITY_XKB", u"/run/current-system/sw/share/X11/xkb"_s) + u"/rules/evdev.lst"_s);
    if (!file.open(QIODevice::ReadOnly))
        return;
    const QHash<QByteArray, QByteArray> words = readTranslations(QDir::cleanPath(QFileInfo(file).path() + u"/../../../locale/fr/LC_MESSAGES/xkeyboard-config.mo"_s));
    const auto french = [&](const QString &name) { return QString::fromUtf8(words.value(name.toUtf8(), name.toUtf8())); };
    QString section;
    QVariantList layouts, variants;
    QTextStream in(&file);
    while (!in.atEnd()) {
        const QString line = in.readLine();
        if (line.startsWith(u'!')) {
            section = line.mid(1).trimmed();
            continue;
        }
        const QString id = line.trimmed().section(u' ', 0, 0);
        QString name = line.trimmed().mid(id.size()).trimmed();
        if (id.isEmpty() || id == "custom"_L1)
            continue;
        if (section == "layout"_L1) {
            layouts.append(QVariantMap { { u"layout"_s, id }, { u"variant"_s, QString() }, { u"name"_s, name }, { u"french"_s, french(name) } });
        } else if (section == "variant"_L1) {
            const QString layout = name.section(u':', 0, 0);
            name = name.section(u':', 1).trimmed();
            variants.append(QVariantMap { { u"layout"_s, layout }, { u"variant"_s, id }, { u"name"_s, name }, { u"french"_s, french(name) } });
        }
    }
    m_keyboards = layouts + variants;
}

// ---- Commands ---- //
QProcess *Installer::command(QStringList arguments)
{
    auto *process = new QProcess(this);
    QString program = qEnvironmentVariable("NIHILITY_INSTALL", u"nihility-install"_s);
    // The live system lets its user do everything without a password.
    if (!m_demo) {
        arguments.prepend(program);
        arguments.prepend(u"-n"_s);
        program = u"sudo"_s;
    }
    process->setProgram(program);
    process->setArguments(arguments);
    return process;
}

void Installer::detect()
{
    if (m_detecting)
        return;
    m_detecting = true;
    emit factsChanged();
    QProcess *process = command({ m_demo ? u"detect-demo"_s : u"detect"_s });
    const auto finish = [this, process] {
        if (!m_detecting)
            return;
        m_facts = QJsonDocument::fromJson(process->readAllStandardOutput()).object().toVariantMap();
        m_detecting = false;
        process->deleteLater();
        emit factsChanged();
    };
    connect(process, &QProcess::finished, this, finish);
    connect(process, &QProcess::errorOccurred, this, finish);
    process->start();
}

// Measures what NihilityOS can take on a disk. It reads the whole file table, so it can last some seconds.
void Installer::look(const QString &disk)
{
    const int turn = ++m_look;
    m_looking = true;
    m_room.clear();
    emit roomChanged();
    QProcess *process = command({ m_demo ? u"room-demo"_s : u"room"_s, disk });
    const auto finish = [this, process, turn] {
        process->deleteLater();
        // Another disk was chosen since.
        if (turn != m_look || !m_looking)
            return;
        m_room = QJsonDocument::fromJson(process->readAllStandardOutput()).object().toVariantMap();
        if (m_room.isEmpty())
            m_room[u"problem"_s] = u"dirty"_s;
        m_looking = false;
        emit roomChanged();
    };
    connect(process, &QProcess::finished, this, finish);
    connect(process, &QProcess::errorOccurred, this, finish);
    process->start();
}

void Installer::checkNetwork()
{
    auto *process = new QProcess(this);
    connect(process, &QProcess::finished, this, [this, process](int code) {
        process->deleteLater();
        const bool online = m_demo || code == 0;
        if (online != m_online) {
            m_online = online;
            emit onlineChanged();
        }
    });
    connect(process, &QProcess::errorOccurred, process, &QObject::deleteLater);
    process->start(u"curl"_s, { u"-sfo"_s, u"/dev/null"_s, u"--max-time"_s, u"8"_s, u"https://cache.nixos.org/nix-cache-info"_s });
}

void Installer::useKeyboard(const QString &layout, const QString &variant)
{
    if (!m_demo)
        QProcess::startDetached(u"nihility-live-keyboard"_s, { layout, variant });
}

void Installer::openPartitionManager()
{
    if (!m_demo)
        QProcess::startDetached(u"partitionmanager"_s, {});
}

void Installer::reboot()
{
    if (!m_demo)
        QProcess::startDetached(u"systemctl"_s, { u"reboot"_s });
}

// ---- Installation ---- //
void Installer::start(const QVariantMap &answers, const QString &password)
{
    if (m_run || m_detecting)
        return;
    clear();
    QFile file(m_folder.filePath(u"answers.json"_s));
    if (!file.open(QIODevice::WriteOnly) || file.write(QJsonDocument(QJsonObject::fromVariantMap(answers)).toJson()) < 0) {
        m_problem = u"answers"_s;
        setState(u"failed"_s);
        return;
    }
    file.close();

    launch({ m_demo ? u"demo"_s : u"run"_s, file.fileName() }, password);
}

void Installer::resume(const QString &id, const QString &password)
{
    if (m_run || m_detecting || id.isEmpty())
        return;
    clear();
    // It can be tried again, unless the script says that there is nothing left.
    m_unfinished = id;
    launch({ m_demo ? u"resume-demo"_s : u"resume"_s, id }, password);
}

void Installer::forget(const QString &id)
{
    if (m_run || m_detecting || id.isEmpty())
        return;
    m_unfinished.clear();
    // Nothing else starts until the disks are read again.
    m_detecting = true;
    emit factsChanged();
    QProcess *process = command({ m_demo ? u"forget-demo"_s : u"forget"_s, id });
    const auto finish = [this, process] {
        process->deleteLater();
        m_detecting = false;
        detect();
    };
    connect(process, &QProcess::finished, this, finish);
    connect(process, &QProcess::errorOccurred, this, [finish](QProcess::ProcessError error) {
        if (error == QProcess::FailedToStart)
            finish();
    });
    process->start();
}

void Installer::clear()
{
    m_log.clear();
    m_warnings.clear();
    m_problem.clear();
    m_unfinished.clear();
    m_cause.clear();
    m_step.clear();
    m_progress = 0;
    m_waiting = false;
    m_downloadSize = 0;
    emit stepChanged();
    emit progressChanged();
}

void Installer::launch(const QStringList &arguments, const QString &password)
{
    m_run = command(arguments);
    m_run->setProcessChannelMode(QProcess::MergedChannels);
    connect(m_run, &QProcess::readyReadStandardOutput, this, [this] {
        while (m_run && m_run->canReadLine())
            read(QString::fromUtf8(m_run->readLine()).trimmed());
    });
    const auto finish = [this] {
        if (!m_run)
            return;
        read(QString::fromUtf8(m_run->readAll()).trimmed());
        const bool good = m_run->error() != QProcess::FailedToStart && m_run->exitStatus() == QProcess::NormalExit
            && m_run->exitCode() == 0 && m_step == "done"_L1;
        m_run->deleteLater();
        m_run = nullptr;
        if (!good && m_problem.isEmpty())
            m_problem = u"unknown"_s;
        if (m_problem == "disk-changed"_L1)
            m_unfinished.clear();
        // The last "error:" of Nix is the closest to the reason. "Error:" is ours, and only says which step failed.
        if (!good) {
            const auto line = std::find_if(m_log.crbegin(), m_log.crend(), [](const QString &one) { return one.contains("error:"_L1) && !one.trimmed().endsWith(u':'); });
            m_cause = line == m_log.crend() ? QString() : line->trimmed().left(300);
        }
        setState(good ? u"done"_s : u"failed"_s);
    };
    connect(m_run, &QProcess::finished, this, finish);
    connect(m_run, &QProcess::errorOccurred, this, [this, finish](QProcess::ProcessError error) {
        if (error == QProcess::FailedToStart)
            finish();
    });
    setState(u"running"_s);
    m_run->start();
    // The password is never in a file or in the list of programs.
    m_run->write(password.toUtf8() + '\n');
    m_run->closeWriteChannel();
}

void Installer::read(const QString &line)
{
    if (line.isEmpty())
        return;
    const QString value = line.section(u' ', 1);
    if (line.startsWith("@step "_L1)) {
        m_step = value;
        m_progress = 0;
        emit stepChanged();
        emit progressChanged();
    } else if (line.startsWith("@progress "_L1)) {
        m_progress = value.toInt();
        emit progressChanged();
    } else if (line.startsWith("@error "_L1)) {
        m_problem = value;
    } else if (line == "@waiting"_L1 || line.startsWith("@waiting "_L1)) {
        m_waiting = !value.isEmpty();
        emit stepChanged();
    } else if (line.startsWith("@size "_L1)) {
        m_downloadSize = value.toDouble();
        emit stepChanged();
    } else if (line.startsWith("@unfinished "_L1)) {
        m_unfinished = value;
    } else if (line.startsWith("@warning "_L1)) {
        m_warnings.append(value);
    } else {
        m_log.append(line);
        if (m_log.size() > 5000)
            m_log.removeFirst();
        emit lineAdded(line);
    }
}

// For a chat or a forum, from the browser of the live system.
void Installer::copyReport()
{
    const QString head = u"NihilityOS, installation: %1, step: %2, problem: %3\n%4\n\n"_s.arg(m_state, m_step, m_problem, m_facts.value(u"cards"_s).toStringList().join(u'\n'));
    QGuiApplication::clipboard()->setText(head + m_log.mid(qMax(0, m_log.size() - 200)).join(u'\n'));
}

QString Installer::phoneCode()
{
    // The page is public. Only the names of our own steps and problems, and the graphics card: no text of the log,
    // it can hold the name of the person or of the computer.
    const QString body = u"Step: %1\nProblem: %2\nCard: %3\n\nWhat I saw: \n"_s.arg(m_step, m_problem, m_facts.value(u"cards"_s).toStringList().join(u", "_s).left(120));
    QUrl url(u"https://github.com/Yuna404/NihilityOS/issues/new"_s);
    QUrlQuery query;
    query.addQueryItem(u"title"_s, u"Installation: %1 (%2)"_s.arg(m_problem, m_step));
    query.addQueryItem(u"body"_s, QString::fromLatin1(QUrl::toPercentEncoding(body)));
    url.setQuery(query);
    const QString file = m_folder.filePath(u"code.svg"_s);
    QProcess process;
    process.start(u"qrencode"_s, { u"-t"_s, u"SVG"_s, u"-l"_s, u"L"_s, u"-m"_s, u"2"_s, u"-o"_s, file });
    process.write(url.toEncoded());
    process.closeWriteChannel();
    return process.waitForFinished(3000) && process.exitCode() == 0 ? QUrl::fromLocalFile(file).toString() : QString();
}

void Installer::backToQuestions()
{
    if (!m_run)
        setState(u"idle"_s);
}

void Installer::setState(const QString &state)
{
    m_state = state;
    emit stateChanged();
}
