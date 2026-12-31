#pragma once

#include <QLocale>
#include <QObject>
#include <QVariantMap>

// The Acheron dark colors of Nihility Center, and the language of the window.
class Theme : public QObject {
    Q_OBJECT
    Q_PROPERTY(QVariantMap colors READ colors CONSTANT)
    Q_PROPERTY(bool french READ french WRITE setFrench NOTIFY frenchChanged)

public:
    using QObject::QObject;
    QVariantMap colors() const
    {
        return {
            { "window", "#0e1226" }, { "sidebar", "#090c1a" }, { "surface", "#151a34" },
            { "surfaceHover", "#1b2142" }, { "surfaceAlt", "#252d57" }, { "border", "#2d365c" },
            { "text", "#eef0ff" }, { "textMuted", "#a8b2de" }, { "accent", "#ff4769" },
            { "accentHover", "#ff6b87" }, { "accentSoft", "#26ff4769" }, { "onAccent", "#16050b" },
            { "second", "#a49eff" }, { "secondSoft", "#268f88ff" }, { "danger", "#ff8f6b" },
            { "dangerSoft", "#26ff6e40" }, { "warning", "#f2c97d" }, { "warningSoft", "#22f2c97d" },
        };
    }
    bool french() const { return m_french; }
    void setFrench(bool french)
    {
        if (french == m_french)
            return;
        m_french = french;
        emit frenchChanged();
    }

signals:
    void frenchChanged();

private:
    bool m_french = QLocale::system().language() == QLocale::French;
};
