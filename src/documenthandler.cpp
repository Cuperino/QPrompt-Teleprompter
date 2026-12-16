/****************************************************************************
 **
 ** QPrompt
 ** Copyright (C) 2020-2026 Javier O. Cordero Pérez
 **
 ** This file is part of QPrompt.
 **
 ** This program is free software: you can redistribute it and/or modify
 ** it under the terms of the GNU General Public License as published by
 ** the Free Software Foundation, version 3 of the License.
 **
 ** This program is distributed in the hope that it will be useful,
 ** but WITHOUT ANY WARRANTY; without even the implied warranty of
 ** MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 ** GNU General Public License for more details.
 **
 ** You should have received a copy of the GNU General Public License
 ** along with this program.  If not, see <http://www.gnu.org/licenses/>.
 **
 ****************************************************************************/

/****************************************************************************
 **
 ** Copyright (C) 2017 The Qt Company Ltd.
 ** Contact: https://www.qt.io/licensing/
 **
 ** This file, for the most part, consists of code from examples of the Qt Toolkit.
 **
 ** $QT_BEGIN_LICENSE:BSD$
 ** Commercial License Usage
 ** Licensees holding valid commercial Qt licenses may use this file in
 ** accordance with the commercial license agreement provided with the
 ** Software or, alternatively, in accordance with the terms contained in
 ** a written agreement between you and The Qt Company. For licensing terms
 ** and conditions see https://www.qt.io/terms-conditions. For further
 ** information use the contact form at https://www.qt.io/contact-us.
 **
 ** BSD License Usage
 ** Alternatively, you may use the original examples code in this file under
 ** the terms of the BSD license as follows:
 **
 ** "Redistribution and use in source and binary forms, with or without
 ** modification, are permitted provided that the following conditions are
 ** met:
 **   * Redistributions of source code must retain the above copyright
 **     notice, this list of conditions and the following disclaimer.
 **   * Redistributions in binary form must reproduce the above copyright
 **     notice, this list of conditions and the following disclaimer in
 **     the documentation and/or other materials provided with the
 **     distribution.
 **   * Neither the name of The Qt Company Ltd nor the names of its
 **     contributors may be used to endorse or promote products derived
 **     from this software without specific prior written permission.
 **
 **
 ** THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS
 ** "AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT
 ** LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR
 ** A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT
 ** OWNER OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL,
 ** SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT
 ** LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE,
 ** DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY
 ** THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
 ** (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
 ** OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE."
 **
 ** $QT_END_LICENSE$
 **
 ****************************************************************************/

#include "documenthandler.h"

#ifdef HUNSPELL_ENABLED
#include "spellchecker.h"
#include "spellhighlighter.h"
#ifdef VOSK_ENABLED
#include "voicefollower.h"
#include <QAudioDevice>
#include <QMediaDevices>
#endif
#endif

#include <vector>
#if defined(Q_OS_ANDROID)
#include <QJniObject>
#include <QCoreApplication>
#include <qnativeinterface.h>
#endif
#if defined(Q_OS_ANDROID) || defined(Q_OS_IOS) || defined(Q_OS_WASM) || defined(Q_OS_WATCHOS) || defined(Q_OS_QNX)
#include <QGuiApplication>
#else
#include <QApplication>
#endif
#include <QFile>
#include <QFileInfo>
#include <QFileSelector>
#include <QFileSystemWatcher>
#include <QMimeDatabase>
#include <QQmlFile>
#include <QQmlFileSelector>
#include <QQuickTextDocument>
#include <QLocale>
#include <QSettings>
#include <QTextCharFormat>
#include <QAbstractTextDocumentLayout>
#include <QImage>
#include <QTextImageFormat>
#if QT_VERSION >= QT_VERSION_CHECK(6, 0, 0)
#include <QStringConverter>
#else
#include <QTextCodec>
#endif
#include <QClipboard>
#include <QDebug>
#include <QKeySequence>
#include <QMimeData>
#include <QNetworkReply>
#include <QProcess>
#include <QRegularExpression>
#include <QTemporaryFile>
#include <QTextBlock>
#include <QTextDocument>
#include <QDrag>
#include <QTextDocumentFragment>
#include <QTimer>
#if defined(Q_OS_WINDOWS)
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <windows.h>
#endif
#ifdef DBUS_ENABLED
#include <QDBusConnection>
#include <QDBusMessage>
#include <QDBusObjectPath>
#include <QDBusReply>
#endif

DocumentHandler::DocumentHandler(QObject *parent)
    : QObject(parent)
    , m_document(nullptr)
    , m_cursorPosition(-1)
    , m_selectionStart(0)
    , m_selectionEnd(0)
    , _markersModel(nullptr)

{
#if (defined(Q_OS_MACOS) || defined(Q_OS_IOS))
    QSettings settings(QCoreApplication::organizationDomain(), QCoreApplication::applicationName());
#else
    QSettings settings(QCoreApplication::organizationName(), QCoreApplication::applicationName().toLower());
#endif
    m_autoReload = settings.value("editor/autoReload", "true").toBool();

    _markersModel = new MarkersModel();
    _fileSystemWatcher = new QFileSystemWatcher();
    pdf_importer = QLatin1String("TextExtraction");

    m_network = new QNetworkAccessManager(this);
    m_cache = new QTemporaryFile(this);
    connect(m_network, &QNetworkAccessManager::finished, this, &DocumentHandler::loadFromNetworkFinihed);

#if !(defined(Q_OS_ANDROID) || defined(Q_OS_IOS) || defined(Q_OS_WASM) || defined(Q_OS_WATCHOS))
    m_fontDialog = new SystemFontChooserDialog();
    connect(m_fontDialog, &SystemFontChooserDialog::fontFamilyChanged, this, &DocumentHandler::setFontFamily);
#endif

#ifdef HUNSPELL_ENABLED
    const QStringList savedLanguages = settings.value(QStringLiteral("editor/spellCheckLanguages")).toStringList();
    m_spellChecker = std::make_unique<SpellChecker>(QStringLiteral("en_US"));
    if (!savedLanguages.isEmpty())
        m_spellChecker->setLanguages(savedLanguages);
#endif
}

DocumentHandler::~DocumentHandler()
{
    if (m_voiceThread.isRunning()) {
        m_voiceThread.quit();
        m_voiceThread.wait();
    }
#ifdef DBUS_ENABLED
    releaseSleepInhibition();
#endif
}

QQuickTextDocument *DocumentHandler::document() const
{
    return m_document;
}

// QAbstractListModel *DocumentHandler::markers() const
MarkersModel *DocumentHandler::markers() const
{
    //     QAbstractListModel *model = _markersModel;
    //     return model ;
    return _markersModel;
}

namespace {
constexpr QRgb KARAOKE_PAST_RGB = 0xFF7A7A7A;
constexpr QRgb KARAOKE_ACTIVE_RGB = 0xFFFFD400;
constexpr QRgb KARAOKE_FUTURE_RGB = 0xFFFFFFFF;

// Colora le righe in base a quella letta ora: già lette grigie, attiva gialla, da leggere bianche.
// Usa i formati aggiuntivi del layout: non modifica il documento né la cronologia di annullamento.
class KaraokeHighlighter : public QSyntaxHighlighter
{
public:
    using QSyntaxHighlighter::QSyntaxHighlighter;
    void setState(bool enabled, int activeBlock)
    {
        if (enabled == m_enabled && activeBlock == m_activeBlock)
            return;
        m_enabled = enabled;
        m_activeBlock = activeBlock;
        rehighlight();
    }

protected:
    void highlightBlock(const QString &text) override
    {
        if (!m_enabled || text.isEmpty())
            return;
        const int number = currentBlock().blockNumber();
        QTextCharFormat format;
        format.setForeground(QColor::fromRgba(number < m_activeBlock ? KARAOKE_PAST_RGB : (number == m_activeBlock ? KARAOKE_ACTIVE_RGB : KARAOKE_FUTURE_RGB)));
        setFormat(0, text.length(), format);
    }

private:
    bool m_enabled = false;
    int m_activeBlock = -1;
};
} // namespace

void DocumentHandler::setDocument(QQuickTextDocument *document)
{
    if (document == m_document)
        return;

    if (m_document)
        m_document->textDocument()->disconnect(this);
    m_document = document;
    if (m_document) {
        m_document->textDocument()->setDefaultStyleSheet(QLatin1String(
            "body{margin:0;padding:0;color:\"#FFFFFF\";}a:link,a:visited,a:hover,a:active,a:before,a:after{text-decoration:overline;color:\"#FFFFFF\";"
            "background-color:rgba(0,0,0,0.0);}blockquote,address,cite,code,pre,h1,h2,h3,h4,h5,h6,table,tbody,td,th,thead,tr,dl,dt,tt{white-"
            "space:pre-wrap;line-height:100%;margin:0;padding:0;border-width:2px;border-collapse:collapse;border-style:solid;border-color:\"#"
            "404040\";background-color:rgba(0,0,0,0.0);font-weight:normal;}table,tbody,thead{width:100%;}table,tbody,thead,td,th,tr{border:1pt;valign:top;"
            "background-color:rgba(0,0,0,0.0);}img{margin:5pt;width:50vw;}p{margin:0;}h1,h2,h3,h4,h5,h6{font-size:medium;font-weight:normal;}"));
        connect(m_document->textDocument(), &QTextDocument::modificationChanged, this, &DocumentHandler::modifiedChanged);
        connect(m_document->textDocument(), &QTextDocument::contentsChanged, this, &DocumentHandler::setMarkersListDirty);
#ifdef HUNSPELL_ENABLED
        m_spellHighlighter.reset();
        if (m_spellChecker && m_spellChecker->isValid()) {
            m_spellHighlighter = std::make_unique<SpellHighlighter>(m_spellChecker.get());
            m_spellHighlighter->setDocument(m_document->textDocument());
            m_spellHighlighter->setEnabled(m_spellCheckEnabled);
        }
#endif
        m_karaokeHighlighter = std::make_unique<KaraokeHighlighter>(m_document->textDocument());
        setKaraokePosition(m_karaokePosition);
    }
    Q_EMIT documentChanged();
}

bool DocumentHandler::spellCheckEnabled() const
{
#ifdef HUNSPELL_ENABLED
    return m_spellCheckEnabled;
#else
    return false;
#endif
}

void DocumentHandler::setSpellCheckEnabled(bool enabled)
{
#ifdef HUNSPELL_ENABLED
    if (enabled == m_spellCheckEnabled)
        return;
    m_spellCheckEnabled = enabled;
    if (m_spellHighlighter)
        m_spellHighlighter->setEnabled(enabled);
    Q_EMIT spellCheckEnabledChanged();
#else
    Q_UNUSED(enabled);
#endif
}

QString DocumentHandler::spellCheckLanguage() const
{
#ifdef HUNSPELL_ENABLED
    return m_spellChecker ? m_spellChecker->language() : QString();
#else
    return QString();
#endif
}

void DocumentHandler::setSpellCheckLanguage(const QString &language)
{
#ifdef HUNSPELL_ENABLED
    if (!m_spellChecker)
        return;
    if (language == m_spellChecker->language())
        return;
    if (m_spellChecker->setLanguage(language)) {
        if (m_spellHighlighter)
            m_spellHighlighter->rehighlight();
        Q_EMIT spellCheckLanguageChanged();
    }
#else
    Q_UNUSED(language);
#endif
}

QStringList DocumentHandler::spellCheckSuggestions(int position) const
{
#ifdef HUNSPELL_ENABLED
    if (!m_spellChecker || !m_document)
        return {};
    QTextCursor cursor(m_document->textDocument());
    cursor.setPosition(position);
    cursor.select(QTextCursor::WordUnderCursor);
    const QString word = cursor.selectedText();
    if (word.isEmpty() || m_spellChecker->spell(word))
        return {};
    return m_spellChecker->suggest(word);
#else
    Q_UNUSED(position);
    return {};
#endif
}

QVariantMap DocumentHandler::spellCheckInfoAt(int position) const
{
    QVariantMap info;
    info.insert(QStringLiteral("misspelled"), false);
    info.insert(QStringLiteral("word"), QString());
    info.insert(QStringLiteral("start"), -1);
    info.insert(QStringLiteral("end"), -1);
    info.insert(QStringLiteral("suggestions"), QStringList());
#ifdef HUNSPELL_ENABLED
    if (!m_spellChecker || !m_document)
        return info;
    QTextCursor cursor(m_document->textDocument());
    cursor.setPosition(position);
    cursor.select(QTextCursor::WordUnderCursor);
    const QString word = cursor.selectedText();
    if (word.isEmpty() || m_spellChecker->spell(word))
        return info;
    QStringList suggestions = m_spellChecker->suggest(word);
    if (suggestions.size() > 5)
        suggestions = suggestions.mid(0, 5);
    info.insert(QStringLiteral("misspelled"), true);
    info.insert(QStringLiteral("word"), word);
    info.insert(QStringLiteral("start"), cursor.selectionStart());
    info.insert(QStringLiteral("end"), cursor.selectionEnd());
    info.insert(QStringLiteral("suggestions"), suggestions);
#else
    Q_UNUSED(position);
#endif
    return info;
}

void DocumentHandler::replaceRange(int start, int end, const QString &replacement)
{
    if (!m_document || start < 0 || end < start)
        return;
    QTextCursor cursor(m_document->textDocument());
    cursor.beginEditBlock();
    cursor.setPosition(start);
    cursor.setPosition(end, QTextCursor::KeepAnchor);
    cursor.insertText(replacement);
    cursor.endEditBlock();
}

void DocumentHandler::addToDictionary(const QString &word)
{
#ifdef HUNSPELL_ENABLED
    addCustomWord(word);
#else
    Q_UNUSED(word);
#endif
}

QStringList DocumentHandler::spellCheckLanguages() const
{
#ifdef HUNSPELL_ENABLED
    return m_spellChecker ? m_spellChecker->languages() : QStringList();
#else
    return {};
#endif
}

void DocumentHandler::setSpellCheckLanguages(const QStringList &languages)
{
#ifdef HUNSPELL_ENABLED
    if (!m_spellChecker)
        return;
    if (languages == m_spellChecker->languages())
        return;
    m_spellChecker->setLanguages(languages);
    if (m_spellHighlighter && m_spellChecker->isValid()) {
        m_spellHighlighter->rehighlight();
    } else if (m_document && m_spellChecker->isValid()) {
        m_spellHighlighter = std::make_unique<SpellHighlighter>(m_spellChecker.get());
        m_spellHighlighter->setDocument(m_document->textDocument());
        m_spellHighlighter->setEnabled(m_spellCheckEnabled);
    }
#if (defined(Q_OS_MACOS) || defined(Q_OS_IOS))
    QSettings settings(QCoreApplication::organizationDomain(), QCoreApplication::applicationName());
#else
    QSettings settings(QCoreApplication::organizationName(), QCoreApplication::applicationName().toLower());
#endif
    settings.setValue(QStringLiteral("editor/spellCheckLanguages"), m_spellChecker->languages());
    Q_EMIT spellCheckLanguagesChanged();
    Q_EMIT spellCheckLanguageChanged();
#else
    Q_UNUSED(languages);
#endif
}

QStringList DocumentHandler::availableDictionaries() const
{
#ifdef HUNSPELL_ENABLED
    return SpellChecker::availableDictionaries();
#else
    return {};
#endif
}

QStringList DocumentHandler::customWords() const
{
#ifdef HUNSPELL_ENABLED
    return m_spellChecker ? m_spellChecker->customWords() : QStringList();
#else
    return {};
#endif
}

bool DocumentHandler::addCustomWord(const QString &word)
{
#ifdef HUNSPELL_ENABLED
    if (!m_spellChecker)
        return false;
    if (!m_spellChecker->addCustomWord(word))
        return false;
    if (m_spellHighlighter)
        m_spellHighlighter->rehighlight();
    Q_EMIT customWordsChanged();
    return true;
#else
    Q_UNUSED(word);
    return false;
#endif
}

bool DocumentHandler::removeCustomWord(const QString &word)
{
#ifdef HUNSPELL_ENABLED
    if (!m_spellChecker)
        return false;
    if (!m_spellChecker->removeCustomWord(word))
        return false;
    if (m_spellHighlighter)
        m_spellHighlighter->rehighlight();
    Q_EMIT customWordsChanged();
    return true;
#else
    Q_UNUSED(word);
    return false;
#endif
}

QString DocumentHandler::dictionaryDisplayName(const QString &code) const
{
    if (code.isEmpty())
        return QString();
    QString normalized = code;
    normalized.replace(QLatin1Char('-'), QLatin1Char('_'));
    QLocale locale(normalized);
    if (locale.language() == QLocale::C || locale.language() == QLocale::AnyLanguage)
        return QString();
    const QString lang = QLocale::languageToString(locale.language());
    const QString country = locale.territory() == QLocale::AnyTerritory
        ? QString()
        : QLocale::territoryToString(locale.territory());
    return country.isEmpty() ? lang : QStringLiteral("%1 (%2)").arg(lang, country);
}

bool DocumentHandler::removeCustomWords(const QStringList &words)
{
#ifdef HUNSPELL_ENABLED
    if (!m_spellChecker)
        return false;
    bool any = false;
    for (const QString &w : words) {
        if (m_spellChecker->removeCustomWord(w))
            any = true;
    }
    if (any) {
        if (m_spellHighlighter)
            m_spellHighlighter->rehighlight();
        Q_EMIT customWordsChanged();
    }
    return any;
#else
    Q_UNUSED(words);
    return false;
#endif
}

int DocumentHandler::cursorPosition() const
{
    return m_cursorPosition;
}

void DocumentHandler::setCursorPosition(int position)
{
    if (position == m_cursorPosition)
        return;

    m_cursorPosition = position;
    reset();
    Q_EMIT cursorPositionChanged();
}

int DocumentHandler::selectionStart() const
{
    return m_selectionStart;
}

void DocumentHandler::setSelectionStart(int position)
{
    if (position == m_selectionStart)
        return;

    m_selectionStart = position;
    Q_EMIT selectionStartChanged();
}

int DocumentHandler::selectionEnd() const
{
    return m_selectionEnd;
}

void DocumentHandler::setSelectionEnd(int position)
{
    if (position == m_selectionEnd)
        return;

    m_selectionEnd = position;
    Q_EMIT selectionEndChanged();
}

QString DocumentHandler::fontFamily() const
{
    QTextCursor cursor = textCursor();
    if (cursor.isNull())
        return QString();
    QTextCharFormat format = cursor.charFormat();
    const QFont font = format.font();
    return font.families().length() ? font.families().constFirst() : font.family();
}

void DocumentHandler::setFontFamily(const QString &family)
{
    QTextCharFormat format;
    format.setFontFamilies(QStringList(family));
    mergeFormatOnWordOrSelection(format);
    Q_EMIT fontFamilyChanged(family);
}

QColor DocumentHandler::textColor() const
{
    QTextCursor cursor = textCursor();
    if (cursor.isNull())
        return QColor(Qt::white);
    QTextCharFormat format = cursor.charFormat();
    return format.foreground().color();
}

void DocumentHandler::setTextColor(const QColor &color)
{
    QTextCharFormat format;
    format.setForeground(QBrush(color));
    mergeFormatOnWordOrSelection(format);
    Q_EMIT textColorChanged();
}

QColor DocumentHandler::textBackground() const
{
    QTextCursor cursor = textCursor();
    if (cursor.isNull())
        return QColor(Qt::transparent);
    QTextCharFormat format = cursor.charFormat();
    return format.background().color();
}

void DocumentHandler::setTextBackground(const QColor &color)
{
    QTextCharFormat format;
    format.setBackground(QBrush(color));
    mergeFormatOnWordOrSelection(format);
    Q_EMIT textBackgroundChanged();
}

Qt::Alignment DocumentHandler::alignment() const
{
    QTextCursor cursor = textCursor();
    if (cursor.isNull())
        return Qt::AlignCenter;
    return textCursor().blockFormat().alignment();
}

void DocumentHandler::setAlignment(Qt::Alignment alignment)
{
    QTextBlockFormat format;
    format.setAlignment(alignment);
    QTextCursor cursor = textCursor();
    cursor.mergeBlockFormat(format);
    Q_EMIT alignmentChanged();
}

bool DocumentHandler::bold() const
{
    QTextCursor cursor = textCursor();
    if (cursor.isNull())
        return false;
    return textCursor().charFormat().fontWeight() > QFont::Normal;
}

void DocumentHandler::setBold(bool bold)
{
    QTextCharFormat format;
    format.setFontWeight(bold ? QFont::Bold : QFont::Normal);
    mergeFormatOnWordOrSelection(format);
    Q_EMIT boldChanged();
}

bool DocumentHandler::italic() const
{
    QTextCursor cursor = textCursor();
    if (cursor.isNull())
        return false;
    return textCursor().charFormat().fontItalic();
}

void DocumentHandler::setItalic(bool italic)
{
    QTextCharFormat format;
    format.setFontItalic(italic);
    mergeFormatOnWordOrSelection(format);
    Q_EMIT italicChanged();
}

bool DocumentHandler::underline() const
{
    QTextCursor cursor = textCursor();
    if (cursor.isNull())
        return false;
    return textCursor().charFormat().fontUnderline();
}

void DocumentHandler::setUnderline(bool underline)
{
    QTextCharFormat format;
    format.setFontUnderline(underline);
    mergeFormatOnWordOrSelection(format);
    Q_EMIT underlineChanged();
}

bool DocumentHandler::strike() const
{
    QTextCursor cursor = textCursor();
    if (cursor.isNull())
        return false;
    return textCursor().charFormat().fontStrikeOut();
}

void DocumentHandler::setStrike(bool strike)
{
    QTextCharFormat format;
    format.setFontStrikeOut(strike);
    mergeFormatOnWordOrSelection(format);
    Q_EMIT strikeChanged();
}

bool DocumentHandler::subscript() const
{
    QTextCursor cursor = textCursor();
    if (cursor.isNull())
        return false;
    return textCursor().charFormat().verticalAlignment() == QTextCharFormat::AlignSubScript;
}

void DocumentHandler::setSubscript(bool subscript)
{
    QTextCharFormat format;
    if (subscript)
        format.setVerticalAlignment(QTextCharFormat::AlignSubScript);
    else
        format.setVerticalAlignment(QTextCharFormat::AlignNormal);
    mergeFormatOnWordOrSelection(format);
    Q_EMIT verticalAlignmentChanged();
}

bool DocumentHandler::superscript() const
{
    QTextCursor cursor = textCursor();
    if (cursor.isNull())
        return false;
    return textCursor().charFormat().verticalAlignment() == QTextCharFormat::AlignSuperScript;
}

void DocumentHandler::setSuperscript(bool superscript)
{
    QTextCharFormat format;
    if (superscript)
        format.setVerticalAlignment(QTextCharFormat::AlignSuperScript);
    else {
        format.setVerticalAlignment(QTextCharFormat::AlignNormal);
        // format.setFontPointSize(12);
    }
    mergeFormatOnWordOrSelection(format);
    Q_EMIT verticalAlignmentChanged();
}

int DocumentHandler::fontCapitalization() const
{
    QTextCursor cursor = textCursor();
    if (cursor.isNull())
        return QFont::MixedCase;
    return textCursor().charFormat().font().capitalization();
}

void DocumentHandler::setFontCapitalization(int capitalization)
{
    QTextCharFormat format;
    format.setFontCapitalization(static_cast<QFont::Capitalization>(capitalization));
    mergeFormatOnWordOrSelection(format);
    Q_EMIT fontCapitalizationChanged();
}

bool DocumentHandler::selectionIsLowerCase() const
{
    QTextCursor cursor = textCursor();
    if (cursor.isNull())
        return true;
    const QString text = cursor.selectedText();
    return text == text.toLower();
}

bool DocumentHandler::regularMarker() const
{
    QTextCursor cursor = textCursor();
    if (cursor.isNull())
        return false;
    return textCursor().charFormat().isAnchor() && textCursor().charFormat().anchorNames().size() == 0 && textCursor().charFormat().anchorHref() == "#";
}

bool DocumentHandler::namedMarker() const
{
    QTextCursor cursor = textCursor();
    if (cursor.isNull())
        return false;
    return textCursor().charFormat().isAnchor() && (textCursor().charFormat().anchorNames().size() > 0 || (textCursor().charFormat().anchorNames().size() == 0 && textCursor().charFormat().anchorHref() != "#"));
}

void DocumentHandler::setKeyMarker(QString keyCodeString = QLatin1String(""))
{
    const bool enable = keyCodeString.length();
    if (!enable)
        return;
    QTextCharFormat format;
    // qDebug() << keyCodeString;
    // Dev: in future versions, append, don't replace prior non-key values.
    format.setAnchorNames({QLatin1String("key_") + keyCodeString});
    format.setAnchor("#");
    format.setFontUnderline(true);
    format.setFontOverline(true);
    mergeFormatOnWordOrSelection(format);
    this->setMarkersListDirty();
    Q_EMIT markerChanged();
}

#if !(defined(Q_OS_ANDROID) || defined(Q_OS_IOS) || defined(Q_OS_WASM) || defined(Q_OS_WATCHOS))
bool DocumentHandler::showFontDialog()
{
    QTextCursor cursor = textCursor();
    if (!cursor.hasSelection())
        cursor.select(QTextCursor::WordUnderCursor);
    // Trim text and remove invisible character "￼", which represents images
    QString text = cursor.selectedText().trimmed().remove("￼");
    const int length = text.length();
    if (length == 0)
        return true;
    else if (length > 64) {
        text.truncate(64);
        int end = text.lastIndexOf(" ");
        text.truncate(end);
        text = tr("%1…").arg(text);
    }
    m_fontDialog->show(fontFamily(), text);
    return false;
}
#endif

QString DocumentHandler::getMarkerKey()
{
    QString key = QLatin1String("");
    QTextCursor cursor = textCursor();
    if (cursor.isNull())
        return key;
    // Get anchor keyCode
    QStringList names = cursor.charFormat().anchorNames();
    // Convert keyCode to user readable key
    if (!names.isEmpty()) {
        QString keyCodeString = names.first().mid(4);
        QKeySequence seq = QKeySequence(keyCodeString.toInt());
        key = seq.toString();
    } else
        qDebug() << "Empty";
    // Return key string
    return key;
}

void DocumentHandler::setMarkerHref(QString href)
{
    const bool enable = !href.isEmpty();
    QTextCharFormat format;
    format.setAnchor(enable);
    format.setFontUnderline(enable);
    format.setFontOverline(enable);
    if (!href.isEmpty())
        format.setAnchorHref(href);
    mergeFormatOnWordOrSelection(format);
    this->setMarkersListDirty();
    Q_EMIT markerChanged();
}

QString DocumentHandler::getMarkerHref()
{
    QTextCursor cursor = textCursor();
    if (cursor.isNull())
        return QLatin1String("");
    QString href = cursor.charFormat().anchorHref();
    if (href == QLatin1String("#"))
        return QLatin1String("");
    return href;
}

void DocumentHandler::setMarker(bool marker)
{
    QTextCharFormat format;
    qDebug() << marker;
    format.setAnchor(marker);
    format.setFontUnderline(marker);
    format.setFontOverline(marker);
    if (marker)
        format.setAnchorHref(QLatin1String("#"));
    else {
        format.clearProperty(QTextFormat::AnchorHref);
        format.clearProperty(QTextFormat::AnchorName);
    }
    mergeFormatOnWordOrSelection(format);
    this->setMarkersListDirty();
    Q_EMIT markerChanged();
}

int DocumentHandler::fontSize() const
{
    QTextCursor cursor = textCursor();
    if (cursor.isNull())
        return 0;
    QTextCharFormat format = cursor.charFormat();
    return format.font().pointSize();
}

void DocumentHandler::setFontSize(int size)
{
    if (size <= 0)
        return;

    QTextCursor cursor = textCursor();
    if (cursor.isNull())
        return;

    if (!cursor.hasSelection())
        cursor.select(QTextCursor::WordUnderCursor);

    if (cursor.charFormat().property(QTextFormat::FontPointSize).toInt() == size)
        return;

    QTextCharFormat format;
    format.setFontPointSize(size);
    mergeFormatOnWordOrSelection(format);
    Q_EMIT fontSizeChanged();
}

QString DocumentHandler::fileName() const
{
    const QString filePath = QQmlFile::urlToLocalFileOrQrc(m_fileUrl);
    const QString fileName = QFileInfo(filePath).fileName();
    if (fileName.isEmpty())
        return QStringLiteral("untitled.html");
    return fileName;
}

QString DocumentHandler::fileType() const
{
    return QFileInfo(fileName()).suffix();
}

QUrl DocumentHandler::fileUrl() const
{
    return m_fileUrl;
}

void DocumentHandler::reload(const QString &fileUrl)
{
    m_reloading = true;
    auto url = QUrl(QLatin1String("file://") + fileUrl);
    if (url == m_fileUrl) {
        qWarning() << "reloading";
        load(url);
    }
}

void DocumentHandler::loadFromNetwork(const QUrl &url)
{
    QUrl resultingUrl;
    QNetworkRequest req;
    if (url.isRelative()) {
        resultingUrl.setScheme("http");
        resultingUrl.setHost(url.path());
        resultingUrl.setPort(url.port());
        resultingUrl.setUserName(url.userName());
        resultingUrl.setPassword(url.password());
        resultingUrl.setFragment(url.fragment());
        resultingUrl.setQuery(url.query());
    } else
        resultingUrl = url;
    if (url.isValid()) {
        req = QNetworkRequest(resultingUrl);
        req.setAttribute(QNetworkRequest::RedirectPolicyAttribute, true);
        m_reply = m_network->get(req);
    }
}

void DocumentHandler::loadFromNetworkFinihed()
{
    auto document = m_reply->readAll();

    if (document != "") {
        static QRegularExpression regex_0(
            QLatin1String("((font-size|letter-spacing|word-spacing|font-weight):\\s*-?[\\d]+(?:.[\\d]+)*(?:(?:px)|(?:pt)|(?:em)|(?:ex));?\\s*)"));
        QString html = QString::fromUtf8(document).replace(regex_0, QLatin1String(""));
        setDocumentComesFromNetwork(true);
        m_fileUrl = m_cache->fileName();
        Q_EMIT aboutToReload();
        updateContents(html, Qt::RichText);
        Q_EMIT fileUrlChanged();
    }
}

bool DocumentHandler::autoReload() const
{
    return m_autoReload;
}

void DocumentHandler::setAutoReload(bool enable)
{
#if (defined(Q_OS_MACOS) || defined(Q_OS_IOS))
    QSettings settings(QCoreApplication::organizationDomain(), QCoreApplication::applicationName());
#else
    QSettings settings(QCoreApplication::organizationName(), QCoreApplication::applicationName().toLower());
#endif
    settings.setValue("editor/autoReload", enable);

    m_autoReload = enable;
}

bool DocumentHandler::documentComesFromNetwork() const
{
    return m_documentComesFromNetwork;
}

void DocumentHandler::setDocumentComesFromNetwork(bool comesFromNetwork)
{
    m_documentComesFromNetwork = comesFromNetwork;
    Q_EMIT documentComesFromNetworkChanged();
}

void DocumentHandler::load(const QUrl &fileUrl)
{
    QQmlEngine *engine = qmlEngine(this);
    if (!engine) {
        qWarning() << "load() called before DocumentHandler has QQmlEngine";
        return;
    }

    bool skipAutoReload = false;
    const QUrl path = QQmlFileSelector(engine).selector()->select(fileUrl);
    const QString fileName = QQmlFile::urlToLocalFileOrQrc(path);

    if (QFile::exists(fileName)) {
        QMimeType mime = QMimeDatabase().mimeTypeForFile(fileName);
        QFile file(fileName);
        if (file.open(QFile::ReadOnly)) {
            QByteArray data = file.readAll();
            if (QTextDocument *doc = textDocument()) {
                doc->setBaseUrl(path.adjusted(QUrl::RemoveFilename));
                // File formats managed by Qt
                if (mime.inherits(QLatin1String("text/html"))) {
                    static QRegularExpression regex_0(QLatin1String(
                        "((font-size|letter-spacing|word-spacing|font-weight):\\s*-?[\\d]+(?:.[\\d]+)*(?:(?:px)|(?:pt)|(?:em)|(?:ex));?\\s*)"));
                    QString html = QString::fromUtf8(data).replace(regex_0, QLatin1String(""));
                    updateContents(html, Qt::RichText);
                }
                else if (mime.inherits(QLatin1String("text/markdown")))
                    updateContents(QString::fromUtf8(data), Qt::MarkdownText);
                else if (mime.inherits(QLatin1String("text/plain")))
                    updateContents(QString::fromUtf8(data), Qt::PlainText);
                // File formats imported using external software
                else {
#if !(defined(Q_OS_ANDROID) || defined(Q_OS_IOS) || defined(Q_OS_WASM) || defined(Q_OS_WATCHOS))
                    ImportFormat type = NONE;
                    if (mime.inherits(QLatin1String("application/pdf")))
                        type = PDF;
                    else if (mime.inherits(QLatin1String("application/vnd.oasis.opendocument.text"))) {
                        type = ODT;
                        skipAutoReload = true;
                    } else if (mime.inherits(QLatin1String("application/vnd.openxmlformats-officedocument.wordprocessingml.document"))) {
                        type = DOCX;
                        skipAutoReload = true;
                    } else if (mime.inherits(QLatin1String("application/msword"))) {
                        type = DOC;
                        skipAutoReload = true;
                    } else if (mime.inherits(QLatin1String("application/rtf"))) {
                        type = RTF;
                        skipAutoReload = true;
                    } else if (mime.inherits(QLatin1String("application/x-abiword"))) {
                        type = ABW;
                        skipAutoReload = true;
                    } else if (mime.inherits(QLatin1String("application/epub+zip")))
                        type = EPUB;
                    else if (mime.inherits(QLatin1String("application/x-mobipocket-ebook")))
                        type = MOBI;
                    else if (mime.inherits(QLatin1String("application/vnd.amazon.ebook")))
                        type = AZW;
                    else if (mime.inherits(QLatin1String("application/x-iwork-pages-sffpages"))) {
                        type = PAGESX;
                        skipAutoReload = true;
                    } else if (mime.inherits(QLatin1String("application/vnd.apple.pages"))) {
                        type = PAGES;
                        skipAutoReload = true;
                    }
                    // Dev: If type is incompatible and system isn't iOS, iPadOS, tvOS, watchOS, VxWorks, or the Universal Windows Platform
                    if (type != NONE) {
                        QString html = import(fileName, type);
                        // Process as HTML, even if it is plain text such that it gets rid of unnecessary whitespace.
                        updateContents(html, Qt::RichText);
                    }
                    // Read as raw or text file
                    else {
#endif
                        // Interpret RAW data using Qt's auto detection
#if QT_VERSION >= QT_VERSION_CHECK(6, 0, 0)
                        updateContents(QString::fromUtf8(data), Qt::AutoText);
#else
                        QTextCodec *codec = QTextCodec::codecForName("utf-8");
                        updateContents(codec->toUnicode(data));
#endif
#if !(defined(Q_OS_ANDROID) || defined(Q_OS_IOS) || defined(Q_OS_WASM) || defined(Q_OS_WATCHOS))
                    }
#endif
                }
                doc->setModified(false);
            }
            reset();
        }
        bool newPath = false;
        if (path != this->fileUrl())
            newPath = true;
        if (path.isLocalFile() && newPath && _fileSystemWatcher != nullptr) {
            _fileSystemWatcher->removePath(QQmlFile::urlToLocalFileOrQrc(this->fileUrl()));
            if (!skipAutoReload || autoReload()) {
                _fileSystemWatcher->addPath(fileName);
                connect(_fileSystemWatcher, &QFileSystemWatcher::fileChanged, this, &DocumentHandler::reload, Qt::UniqueConnection);
            }
        }
    }

    m_fileUrl = fileUrl;

    if (m_reloading)
        m_reloading = false;
    else
        document()->textDocument()->clearUndoRedoStacks();

    setDocumentComesFromNetwork(false);
    Q_EMIT fileUrlChanged();
}

#if !(defined(Q_OS_ANDROID) || defined(Q_OS_IOS) || defined(Q_OS_WASM) || defined(Q_OS_WATCHOS))
QString DocumentHandler::import(const QString &fileName, ImportFormat type)
{
    QString program = QLatin1String("");
    QStringList arguments;

    //// Preferring TextExtraction over alternatives for its better support for RTL languages.
    // if (type == PDF) {
    //     program = pdf_importer;
    //     arguments << fileName;
    // }
    // else
    // Using LibreOffice for most formats because of its ability to preserve formatting while converting to HTML.
    if (type == ODT || type == DOCX || type == DOC || type == RTF || type == ABW || type == PAGESX || type == PAGES) {
#if (defined(Q_OS_MACOS) or defined(Q_OS_IOS))
        QSettings settings(QCoreApplication::organizationDomain(), QCoreApplication::applicationName());
#else
        QSettings settings(QCoreApplication::organizationName(), QCoreApplication::applicationName().toLower());
#endif
#if defined(Q_OS_WINDOWS)
        program = settings.value("paths/soffice", "C:/Program Files/LibreOffice/program/soffice.exe").toString();
        if (program == "")
            program = "C:/Program Files/LibreOffice/program/soffice.exe";
#elif defined(Q_OS_MACOS)
        program = settings.value("paths/soffice", "/Applications/LibreOffice.app").toString();
        if (program == "")
            program = "/Applications/LibreOffice.app";
        program += "/Contents/MacOS/soffice";
#else
        program = settings.value("paths/soffice", "soffice").toString();
        if (program == "")
            program = "soffice";
#endif
        arguments << QLatin1String("--headless") << QLatin1String("--norestore") << QLatin1String("--cat") << QLatin1String("--convert-to") << QLatin1String("html:HTML")
                  << fileName;
    } else if (type == EPUB || type == MOBI || type == AZW) {
        // Dev: not implemented
    }

    // Begin execution of external filter
    QProcess convert(this);
    convert.start(program, arguments);

    if (!convert.waitForFinished())
        return tr("An error occurred while attempting to open file in a third party format. Go to \"Main Menu\", \"Other Settings\", then \"External Tools\" "
                   "to make sure a corresponding import tool is properly configured.")
            .arg(program);

    const QByteArray bytes = convert.readAll();
#if QT_VERSION < QT_VERSION_CHECK(6, 0, 0) && defined(Q_OS_WINDOWS)
    const QTextCodec *codec = QTextCodec::codecForName("utf-8");
    const QString html = codec->toUnicode(bytes.data());
#else
    const QString html = QString::fromStdString(bytes.toStdString());
#endif
    // if (type==DOCX || type==DOC || type==RTF || type==ABW || type==EPUB || type==MOBI || type==AZW)
    //     return filterHtml(html, true);
    return filterHtml(html, false);
}
#endif

void DocumentHandler::updateContents(const QString &text, Qt::TextFormat format) {
    QTextCursor cursor = textCursor();
    cursor.select(QTextCursor::Document);
    cursor.removeSelectedText();
    switch(format) {
    case Qt::PlainText:
        cursor.insertText(text);
        break;
    case Qt::MarkdownText:
        cursor.insertMarkdown(text);
        break;
    case Qt::RichText:
        // Document metadata extraction would happen at this time
        cursor.insertHtml(text);
        break;
    case Qt::AutoText:
        if (Qt::mightBeRichText(text))
            cursor.insertHtml(text);
        else
            cursor.insertText(text);
        break;
    }
    Q_EMIT loaded(format);
}

void DocumentHandler::unblockFileWatcher()
{
    _fileSystemWatcher->blockSignals(false);
}

QString DocumentHandler::toHtml() const
{
    QTextDocument *doc = textDocument();
    if (!doc)
        return QString();
    return doc->toHtml();
}

void DocumentHandler::saveAs(const QUrl &fileUrl)
{
    QTextDocument *doc = textDocument();
    if (!doc)
        return;
    _fileSystemWatcher->blockSignals(true);
#ifdef Q_OS_ANDROID
    // On modern Android (API 30+), WRITE_EXTERNAL_STORAGE is no longer needed for app-scoped storage.
    // Keeping this block for content URI path handling.
    QString filePath = fileUrl.toString();
    QFile file(filePath);
    const bool isHtml = true;
#else
    QString filePath = fileUrl.toLocalFile();
    QFile file(filePath);
    QFileInfo fileInfo = QFileInfo(filePath);
    const bool isHtml = fileInfo.suffix().contains(QLatin1String("html")) || fileInfo.suffix().contains(QLatin1String("htm"))
        || fileInfo.suffix().contains(QLatin1String("xhtml")) || fileInfo.suffix().contains(QLatin1String("HTML"))
        || fileInfo.suffix().contains(QLatin1String("HTM")) || fileInfo.suffix().contains(QLatin1String("XHTML"));
#endif

    if (!file.open(QFile::WriteOnly | QFile::Truncate | (isHtml ? QFile::NotOpen : QFile::Text))) {
        Q_EMIT error(tr("Cannot save: ") + file.errorString());
        return;
    }

    file.write((isHtml ? doc->toHtml() : doc->toPlainText()).toUtf8());
    file.flush();
    file.close();

    doc->setModified(false);

    QTimer::singleShot(2600, this, &DocumentHandler::unblockFileWatcher);

    if (fileUrl == m_fileUrl)
        return;

    m_fileUrl = fileUrl;
    Q_EMIT fileUrlChanged();
}

void DocumentHandler::save()
{
    const QString fileName = QQmlFile::urlToLocalFileOrQrc(m_fileUrl);
    QUrl url;
    url.setUrl(QString::fromStdString(QUrl::toPercentEncoding(fileName, "/:").toStdString()));
    saveAs(url);
}

void DocumentHandler::reset()
{
    Q_EMIT fontFamilyChanged(fontFamily());
    Q_EMIT alignmentChanged();
    Q_EMIT boldChanged();
    Q_EMIT italicChanged();
    Q_EMIT underlineChanged();
    Q_EMIT strikeChanged();
    Q_EMIT markerChanged();
    Q_EMIT fontSizeChanged();
    Q_EMIT textColorChanged();
    Q_EMIT textBackgroundChanged();
    Q_EMIT verticalAlignmentChanged();
    Q_EMIT fontCapitalizationChanged();
}

QTextCursor DocumentHandler::textCursor() const
{
    QTextDocument *doc = textDocument();
    if (!doc)
        return QTextCursor();

    QTextCursor cursor = QTextCursor(doc);
    if (m_selectionStart != m_selectionEnd) {
        cursor.setPosition(m_selectionStart);
        cursor.setPosition(m_selectionEnd, QTextCursor::KeepAnchor);
    } else {
        cursor.setPosition(m_cursorPosition);
    }
    return cursor;
}

QTextDocument *DocumentHandler::textDocument() const
{
    if (!m_document)
        return nullptr;

    return m_document->textDocument();
}

void DocumentHandler::mergeFormatOnWordOrSelection(const QTextCharFormat &format)
{
    QTextCursor cursor = textCursor();
    if (!cursor.hasSelection())
        cursor.select(QTextCursor::WordUnderCursor);
    cursor.mergeCharFormat(format);
}

bool DocumentHandler::modified() const
{
    return m_document && m_document->textDocument()->isModified();
}

void DocumentHandler::setModified(bool m)
{
    if (m_document)
        m_document->textDocument()->setModified(m);
}

QString DocumentHandler::filterHtml(QString html, bool ignoreBlackTextColor = true)
// ignoreBlackTextColor=true is the default because websites tend to force black text color
{
    // Auto-detect content origin
    bool comesFromRecognizedNativeSource = false;
    // Check for native sources, such as LibreOffice, MS Office, WPS Office, and AbiWord
    // Clean RegEx:  (<meta\s?\s*name="?[gG]enerator"?\s?\s*content="(?:(?:(?:(?:Libre)|(?:Open))Office)|(?:Microsoft)))
    static QRegularExpression regex_1(
        QLatin1String("(<meta\\s?\\s*name=\"?[gG]enerator\"?\\s?\\s*content=\"(?:(?:(?:(?:Libre)|(?:Open))Office)|(?:Microsoft)))"),
        QRegularExpression::CaseInsensitiveOption);
    // Clean RegEx:  <!DOCTYPE html PUBLIC "-//ABISOURCE//DTD XHTML plus AWML
    static QRegularExpression regex_2(QLatin1String("<!DOCTYPE html PUBLIC \"-//ABISOURCE//DTD XHTML plus AWML"));
    if (html.contains(regex_1) || html.contains(regex_2)) {
        comesFromRecognizedNativeSource = true;
        ignoreBlackTextColor = false;
    }
    // Check for Google Docs
    // Clean RegEx:  id="docs-internal-guid-
    else if (html.contains(QLatin1String("id=\"docs-internal-guid-")))
        ignoreBlackTextColor = true;
    // No detection available for the online version of MS Office, because it contents bring no identifying signature.
    // Calligra isn't here either because it currently copies straight to text, preserving no formatting.

    // Proceed to Filter

    // Filters that run always:
    // 1. Remove HTML's non-scaling font-size attributes
    // Clean RegEx:  (font-size:\s*[\d]+(?:.[\d]+)*(?:(?:px)|(?:pt)|(?:em)|(?:ex));?\s*)
    static QRegularExpression regex_3(QLatin1String("(font-size:\\s*[\\d]+(?:.[\\d]+)*(?:(?:px)|(?:pt)|(?:em)|(?:ex));?\\s*)"));
    html = html.replace(regex_3, QLatin1String(""));

    // Filters that apply only to native sources:
    if (comesFromRecognizedNativeSource) {
        static QRegularExpression regex_4(QLatin1String(
            "(?:(?:p\\s*{.*(\\scolor:\\s*#[0123456789abcdefABCDEF]{3}(?:[0123456789abcdefABCDEF]{3})?;))|(?:(?:<[bB][oO][dD][yY]\\s).*(\\s(?:(?:text)|("
            "?:v?"
            "link))=\"#[0123456789abcdefABCDEF]{3}(?:[0123456789abcdefABCDEF]{3})?\").*(\\s(?:(?:text)|(?:v?link))=\"#[0123456789abcdefABCDEF]{3}(?:["
            "0123456789abcdefABCDEF]{3})?\").*(\\s(?:(?:text)|(?:v?link))=\"#[0123456789abcdefABCDEF]{3}(?:[0123456789abcdefABCDEF]{3})?\")))"));
        // 2. Remove text color attributes from body and CSS portion.  Running it 3 times ensures text, link, and vlink attributes are removed, irregardless
        // of their order, while keeping regex maintainable Clean RegEx:
        // (?:(?:p\s*{.*(\scolor:\s*#[0123456789abcdefABCDEF]{3}(?:[0123456789abcdefABCDEF]{3})?;))|(?:(?:<[bB][oO][dD][yY]\s).*(\s(?:(?:text)|(?:v?link))="#[0123456789abcdefABCDEF]{3}(?:[0123456789abcdefABCDEF]{3})?").*(\s(?:(?:text)|(?:v?link))="#[0123456789abcdefABCDEF]{3}(?:[0123456789abcdefABCDEF]{3})?").*(\s(?:(?:text)|(?:v?link))="#[0123456789abcdefABCDEF]{3}(?:[0123456789abcdefABCDEF]{3})?")))
        html = html.replace(regex_4, QLatin1String(""));
        // for (int i=0; i<3; ++i)
        //     html =
        //     html.replace(QRegularExpression("(?:(?:<[bB][oO][dD][yY]\\s).*(\\s(?:(?:text)|(?:v?link))=\"#[0123456789abcdefABCDEF]{3}(?:[0123456789abcdefABCDEF]{3})?\"))"),
        //     "");
    }
    // Filters that apply only to non-native sources:
    else // if (!comesFromRecognizedNativeSource)
    {
        // 3. Preserve highlights: Remove background color attributes from all elements except span, which is commonly used for highlights
        // Clean RegEx:
        // (?:<[^sS][^pP][^aA][^nN](?:\s*[^>]*(\s*background(?:-color)?:\s*(?:(?:rgba?\(\d\d?\d?,\s*\d\d?\d?,\s*\d\d?\d?(?:,\s*[01]?(?:[.]\d\d*)?)?\))|(?:#[0-9a-fA-F]{3}(?:[0-9a-fA-F]{3})?));?)\s*[^>]*)*>)
        static QRegularExpression regex_5(
            QLatin1String("(?:<[^sS][^pP][^aA][^nN](?:\\s*[^>]*(\\s*background(?:-color)?:\\s*(?:(?:rgba?\\(\\d\\d?\\d?,\\s*\\d\\d?\\d?,\\s*\\d\\d?\\d?(?"
                              ":,\\s*[01]?(?:[.]\\d\\d*)?)?\\))|(?:#[0-9a-fA-F]{3}(?:[0-9a-fA-F]{3})?));?)\\s*[^>]*)*>)"));
        html = html.replace(regex_5, QLatin1String(""));
    }
    // Manual toggle filters
    if (ignoreBlackTextColor || !comesFromRecognizedNativeSource) {
        // 4. Removal of black colored text attribute, subject to source editor.  Applies to Google Docs, OnlyOffice, Microsoft 365 Office Online and random
        // websites.  Not used in LibreOffice, OpenOffice, WPS Office nor regular MS Office. 8-bit color values bellow 100 are ignored when rgb format is
        // used. Has no effect on LibreOffice because of XML differences; nevertheless, there's no need to ignore dark text colors on LibreOffice because
        // LibreOffice has a correct implementation of default colors.
        // Clean RegEx:
        // (\s*(?:mso-style-textfill-fill-)?color:\s*(?:(?:rgba?\(\d{1,2},\s*\d{1,2},\s*\d{1,2}(?:,\s*[10]?(?:[.]00*)?)?\))|(?:black)|(?:windowtext)|(?:#0{3}(?:0{3})?));?)
        static QRegularExpression regex_6(
            QLatin1String("(\\s*(?:mso-style-textfill-fill-)?color:\\s*(?:(?:rgba?\\(\\d{1,2},\\s*\\d{1,2},\\s*\\d{"
                              "1,2}(?:,\\s*[10]?(?:[.]00*)?)?\\))|(?:black)|(?:windowtext)|(?:#0{3}(?:0{3})?));?)"));
        html = html.replace(regex_6, QLatin1String(""));
    }

    // Filter CSS instructions that prevent text wrapping
    static QRegularExpression regex_7(
        QLatin1String("(((white-space:\\s*(pre|nowrap))|(text-wrap-mode:\\s*nowrap))\\s*;\\s*)"));
    html = html.replace(regex_7, QLatin1String(""));

    // Filter anchors to prevent incorrect keyboard shortcuts
    // Remove IDs and names that don't specify a particular key
    // Clean RegEx:
    // <a(\s+(id|name)="(?!key_\d+).+?")?(\s+(id|name)="(?!key_\d+).+?")?
    static QRegularExpression regex_8(
        QLatin1String("<a(\\s+(id|name)=\"(?!key_\\d+).+?\")?(\\s+(id|name)=\"(?!key_\\d+).+?\")?"));
    html = html.replace(regex_8, QLatin1String("<a"));

    // Filtering complete
    qDebug() << html;
    return html;
}

void DocumentHandler::paste(bool withoutFormating = false)
{
    // qDebug() << "Managed Paste";
#if defined(Q_OS_ANDROID) || defined(Q_OS_IOS) || defined(Q_OS_WASM) || defined(Q_OS_WATCHOS) || defined(Q_OS_QNX)
    const QClipboard *clipboard = QGuiApplication::clipboard();
#else
    const QClipboard *clipboard = QApplication::clipboard();
#endif
    const QMimeData *mimeData = clipboard->mimeData();

    QTextCursor pasteCursor = this->textCursor();
    const int pasteStart = qMin(pasteCursor.anchor(), pasteCursor.position());
    bool pastedText = false;
    if (mimeData->hasHtml()) {
        if (withoutFormating)
            pasteCursor.insertText(mimeData->text());
        else {
            QString filteredHtml = this->filterHtml(mimeData->html());
            pasteCursor.insertHtml(filteredHtml);
        }
        pastedText = true;
    } else if (mimeData->hasText()) {
        pasteCursor.insertText(mimeData->text());
        pastedText = true;
    }
    // Formattazione automatica per la lettura sul testo appena incollato.
    if (pastedText)
        formatRangeForReading(pasteStart, pasteCursor.position());
    // Moved image test to last because having it first breaks pasting from AbiWord
    if (!pastedText && mimeData->hasImage()) {
        // Dev: Add image support
        // setPixmap(qvariant_cast<QPixmap>(mimeData->imageData()));
    }
}

#ifdef VOSK_ENABLED
namespace {
QString voiceModelPath()
{
    const QString fromEnvironment = qEnvironmentVariable("QPROMPT_VOSK_MODEL");
    return fromEnvironment.isEmpty() ? QStringLiteral(VOSK_MODEL_PATH) : fromEnvironment;
}
} // namespace

void DocumentHandler::ensureVoiceFollower()
{
    if (m_voice)
        return;
    auto *follower = new VoiceFollower(voiceModelPath());
    follower->moveToThread(&m_voiceThread);
    connect(&m_voiceThread, &QThread::finished, follower, &QObject::deleteLater);
    connect(follower, &VoiceFollower::heard, this, &DocumentHandler::onVoiceHeard);
    connect(follower, &VoiceFollower::failed, this, &DocumentHandler::voiceFailed);
    connect(follower, &VoiceFollower::speakingChanged, this, [this](bool speaking) {
        m_voiceSpeaking = speaking;
        if (!speaking)
            advanceVoiceLineIfDone();
        Q_EMIT voiceSpeakingChanged();
    });
    m_voice = follower;
    m_voiceThread.start();
    m_voiceInputId = QSettings().value(QStringLiteral("voice/inputId")).toString();
    QMetaObject::invokeMethod(follower, "setDevice", Qt::QueuedConnection, Q_ARG(QByteArray, QByteArray::fromHex(m_voiceInputId.toLatin1())));
}

QVariantList DocumentHandler::voiceInputs() const
{
    QVariantList list;
    QVariantMap systemDefault;
    systemDefault[QStringLiteral("id")] = QString();
    systemDefault[QStringLiteral("name")] = tr("System default");
    list << systemDefault;
    for (const QAudioDevice &device : QMediaDevices::audioInputs()) {
        QVariantMap entry;
        entry[QStringLiteral("id")] = QString::fromLatin1(device.id().toHex());
        entry[QStringLiteral("name")] = device.description();
        list << entry;
    }
    return list;
}

void DocumentHandler::setVoiceInputId(const QString &id)
{
    if (m_voiceInputId == id)
        return;
    m_voiceInputId = id;
    QSettings().setValue(QStringLiteral("voice/inputId"), id);
    if (m_voice) {
        QMetaObject::invokeMethod(m_voice, "setDevice", Qt::QueuedConnection, Q_ARG(QByteArray, QByteArray::fromHex(id.toLatin1())));
        if (m_voiceListening) {
            // Cambia microfono al volo: riparte l'ascolto sulla nuova sorgente.
            QMetaObject::invokeMethod(m_voice, "stop", Qt::QueuedConnection);
            QMetaObject::invokeMethod(m_voice, "start", Qt::QueuedConnection);
        }
    }
    Q_EMIT voiceInputIdChanged();
}

void DocumentHandler::preloadVoice()
{
    ensureVoiceFollower();
    QMetaObject::invokeMethod(m_voice, "preload", Qt::QueuedConnection);
}

void DocumentHandler::setVoiceListening(bool listening)
{
    if (m_voiceListening == listening)
        return;
    QTextDocument *doc = textDocument();
    if (listening && !doc)
        return;
    if (listening) {
        // Parole dello script con la loro posizione nel documento; si riparte dalla riga attiva.
        const QString text = doc->toPlainText();
        static const QRegularExpression word(QStringLiteral("[\\p{L}\\p{N}]+"));
        QStringList words;
        m_voiceWordPositions.clear();
        m_voiceWordBlocks.clear();
        auto it = word.globalMatch(text.toLower());
        while (it.hasNext()) {
            const QRegularExpressionMatch match = it.next();
            words << match.captured();
            m_voiceWordPositions << int(match.capturedStart());
            m_voiceWordBlocks << doc->findBlock(int(match.capturedStart())).blockNumber();
        }
        int startIndex = 0;
        while (startIndex < m_voiceWordPositions.size() && m_voiceWordPositions.at(startIndex) < m_karaokePosition)
            ++startIndex;
        m_voiceMatcher.setWords(words, startIndex);
        m_voiceLastIndex = startIndex - 1;
        ensureVoiceFollower();
        QMetaObject::invokeMethod(m_voice, "start", Qt::QueuedConnection);
    } else if (m_voice) {
        QMetaObject::invokeMethod(m_voice, "stop", Qt::QueuedConnection);
    }
    m_voiceListening = listening;
    Q_EMIT voiceListeningChanged();
}

// Se taci e alla riga attiva mancava al massimo una parola (spesso l'ultima è stata sentita male), passa alla successiva.
void DocumentHandler::advanceVoiceLineIfDone()
{
    const int last = m_voiceLastIndex;
    const int total = int(m_voiceWordPositions.size());
    if (last < 0 || last >= total)
        return;
    int next = last + 1;
    while (next < total && m_voiceWordBlocks.at(next) == m_voiceWordBlocks.at(last))
        ++next;
    const int remaining = next - last - 1;
    if (remaining < 1 || remaining > 1 || next >= total)
        return;
    m_voiceMatcher.jumpTo(next);
    m_voiceLastIndex = next - 1;
    m_voicePosition = m_voiceWordPositions.at(next);
    Q_EMIT voicePositionChanged();
}

void DocumentHandler::onVoiceHeard(const QString &text, bool isFinal)
{
    if (!text.isEmpty())
        m_voiceLastText = text;
    const int index = m_voiceMatcher.update(VoiceMatch::tokens(text), isFinal);
    static const bool debug = qEnvironmentVariableIsSet("QPROMPT_VOICE_DEBUG");
    if (debug)
        qWarning().noquote() << "VOCE" << (isFinal ? "F" : "p") << text << "-> parola" << index << "prossima" << m_voiceMatcher.nextIndex();
    if (index < 0 || index >= m_voiceWordPositions.size())
        return;
    // A fine riga la riga attiva passa subito alla successiva, senza aspettare l'ultima parola (Vosk la riconosce in ritardo):
    // basta l'ultima, oppure la penultima se la riga ha almeno 3 parole.
    int target = index;
    const int totalWords = int(m_voiceWordPositions.size());
    int nextBlockStart = index + 1;
    while (nextBlockStart < totalWords && m_voiceWordBlocks.at(nextBlockStart) == m_voiceWordBlocks.at(index))
        ++nextBlockStart;
    int blockStart = index;
    while (blockStart > 0 && m_voiceWordBlocks.at(blockStart - 1) == m_voiceWordBlocks.at(index))
        --blockStart;
    const int remaining = nextBlockStart - index - 1;
    const int blockLength = nextBlockStart - blockStart;
    if (nextBlockStart < totalWords && (remaining == 0 || (remaining == 1 && blockLength >= 3)))
        target = nextBlockStart;
    m_voiceLastIndex = index;
    m_voicePosition = m_voiceWordPositions.at(target);
    Q_EMIT voicePositionChanged();
}
#else
void DocumentHandler::setVoiceListening(bool)
{
    Q_EMIT voiceFailed(QStringLiteral("Scorrimento a voce non incluso in questa build"));
}
void DocumentHandler::preloadVoice() {}
QVariantList DocumentHandler::voiceInputs() const { return {}; }
void DocumentHandler::setVoiceInputId(const QString &) {}
void DocumentHandler::onVoiceHeard(const QString &, bool) {}
#endif

void DocumentHandler::setKaraokeEnabled(bool enabled)
{
    if (m_karaokeEnabled == enabled)
        return;
    m_karaokeEnabled = enabled;
    setKaraokePosition(m_karaokePosition);
    Q_EMIT karaokeEnabledChanged();
}

void DocumentHandler::setKaraokePosition(int position)
{
    m_karaokePosition = position;
    QTextDocument *doc = textDocument();
    if (!doc || !m_karaokeHighlighter)
        return;
    const int block = doc->findBlock(qBound(0, position, qMax(0, doc->characterCount() - 1))).blockNumber();
    static_cast<KaraokeHighlighter *>(m_karaokeHighlighter.get())->setState(m_karaokeEnabled, block);
    Q_EMIT karaokePositionChanged();
}

namespace {
constexpr int READING_MAX_WORDS_PER_LINE = 4;
constexpr int READING_SOFT_BREAK_WORDS = 1;
constexpr int READING_LINE_HEIGHT_PERCENT = 150;
constexpr int READING_BLOCK_MARGIN_PX = 6;

// Parole che terminano con punto ma non chiudono la frase (abbreviazioni, numeri ordinali).
bool endsWithAbbreviation(const QString &word)
{
    static const QRegularExpression abbreviation(QStringLiteral("^(?:[A-Za-zÀ-ÿ]{1,3}|\\d+|ecc|pag|tel|art|dott|prof|sig|ing|avv|cfr|es|vs|etc)\\.$"),
                                                 QRegularExpression::CaseInsensitiveOption);
    return abbreviation.match(word).hasMatch();
}

// Divide un paragrafo in righe brevi: una frase per riga, frasi lunghe spezzate a virgole e dopo ~10 parole.
QStringList readingLines(const QString &paragraph)
{
    QStringList lines;
    QStringList current;
    const QStringList words = paragraph.split(QLatin1Char(' '), Qt::SkipEmptyParts);
    const auto flush = [&]() {
        if (!current.isEmpty()) {
            lines << current.join(QLatin1Char(' '));
            current.clear();
        }
    };
    for (const QString &word : words) {
        current << word;
        const QChar last = word.back();
        const bool sentenceEnd = (last == QLatin1Char('.') || last == QLatin1Char('!') || last == QLatin1Char('?') || last == QChar(0x2026))
            && !(last == QLatin1Char('.') && endsWithAbbreviation(word));
        const bool softBreak = (last == QLatin1Char(',') || last == QLatin1Char(';') || last == QLatin1Char(':')) && current.size() >= READING_SOFT_BREAK_WORDS;
        if (sentenceEnd || softBreak || current.size() >= READING_MAX_WORDS_PER_LINE)
            flush();
    }
    flush();
    return lines;
}

QString reformatForReading(QString text)
{
    text.replace(QStringLiteral("\r\n"), QStringLiteral("\n")).replace(QLatin1Char('\r'), QLatin1Char('\n'));
    text.replace(QChar(0x2029), QLatin1Char('\n')).replace(QChar(0x2028), QLatin1Char('\n'));
    text.replace(QChar(0x00A0), QLatin1Char(' ')).replace(QChar(0x2019), QLatin1Char('\'')).replace(QChar(0x2018), QLatin1Char('\''));
    text.replace(QChar(0x200B), QString());
    // Paragrafi = blocchi separati da una o più righe vuote; a capo singoli dentro un paragrafo sono solo spazi.
    const QStringList paragraphs = text.split(QRegularExpression(QStringLiteral("\\n[ \\t]*\\n+")), Qt::SkipEmptyParts);
    QStringList out;
    for (QString paragraph : paragraphs) {
        paragraph.replace(QRegularExpression(QStringLiteral("\\s+")), QStringLiteral(" "));
        paragraph = paragraph.trimmed();
        if (paragraph.isEmpty())
            continue;
        // Spazi prima della punteggiatura e punteggiatura senza spazio dopo.
        paragraph.replace(QRegularExpression(QStringLiteral(" +([,;:.!?])")), QStringLiteral("\\1"));
        paragraph.replace(QRegularExpression(QStringLiteral("([,;:!?])(?=[A-Za-zÀ-ÿ])")), QStringLiteral("\\1 "));
        out << readingLines(paragraph).join(QLatin1Char('\n'));
    }
    // Una riga vuota tra un blocco e l'altro.
    return out.join(QStringLiteral("\n\n"));
}
} // namespace

void DocumentHandler::formatRangeForReading(int start, int end)
{
    QTextDocument *doc = textDocument();
    if (!doc || end <= start)
        return;
    QTextCursor cursor(doc);
    cursor.setPosition(start);
    cursor.setPosition(end, QTextCursor::KeepAnchor);
    const QString original = cursor.selectedText();
    const QString formatted = reformatForReading(original);
    if (formatted.isEmpty() || formatted == original)
        return;
    cursor.joinPreviousEditBlock();
    // Mantiene carattere, dimensione e colore dell'inizio della selezione.
    QTextCursor probe(doc);
    probe.setPosition(start + 1);
    const QTextCharFormat charFormat = probe.charFormat();
    cursor.removeSelectedText();
    const int insertStart = cursor.position();
    cursor.insertText(formatted, charFormat);
    // Interlinea ampia e piccolo spazio sotto ogni riga.
    QTextCursor fmt(doc);
    fmt.setPosition(insertStart);
    fmt.setPosition(cursor.position(), QTextCursor::KeepAnchor);
    QTextBlockFormat blockFormat;
    blockFormat.setLineHeight(READING_LINE_HEIGHT_PERCENT, QTextBlockFormat::ProportionalHeight);
    blockFormat.setBottomMargin(READING_BLOCK_MARGIN_PX);
    fmt.mergeBlockFormat(blockFormat);
    cursor.endEditBlock();
}

void DocumentHandler::setScriptText(const QString &text, bool append, bool format)
{
    QTextDocument *doc = textDocument();
    if (!doc)
        return;
    QTextCursor cursor(doc);
    cursor.joinPreviousEditBlock();
    if (!append)
        cursor.select(QTextCursor::Document);
    else
        cursor.movePosition(QTextCursor::End);
    const int start = append ? cursor.position() : 0;
    cursor.insertText(append && start > 0 ? QStringLiteral("\n\n") + text : text);
    cursor.endEditBlock();
    if (format)
        formatRangeForReading(append ? start : 0, textDocument()->characterCount() - 1);
}

QString DocumentHandler::lineAt(int position) const
{
    QTextDocument *doc = textDocument();
    if (!doc || position < 0 || position >= doc->characterCount())
        return QString();
    return doc->findBlock(position).text();
}

void DocumentHandler::formatForReading()
{
    QTextDocument *doc = textDocument();
    if (!doc)
        return;
    formatRangeForReading(0, doc->characterCount() - 1);
}

void DocumentHandler::paste()
{
    paste(false);
}

QPoint DocumentHandler::replaceSelected(QString text)
{
    QTextCursor cursor = this->textCursor();
    if (cursor.selectedText().length()) {
        cursor.beginEditBlock();
        cursor.removeSelectedText();
        const int startPosition = cursor.position();
        cursor.insertText(text);
        const int endPosition = cursor.position();
        cursor.endEditBlock();
        cursor.setPosition(startPosition);
        cursor.setPosition(endPosition, QTextCursor::KeepAnchor);
        this->setSelectionStart(cursor.selectionStart());
        this->setSelectionEnd(cursor.selectionEnd());
    }
    return QPoint(this->selectionStart(), this->selectionEnd());
}

QString DocumentHandler::selectedHtml() const
{
    QTextCursor cursor = textCursor();
    if (!cursor.hasSelection())
        return QString();
    return cursor.selection().toHtml();
}

int DocumentHandler::moveText(int fromStart, int fromEnd, int toPosition)
{
    QTextDocument *doc = textDocument();
    if (!doc || fromStart == fromEnd)
        return toPosition;

    // Don't move if target is within the source range
    if (toPosition >= fromStart && toPosition <= fromEnd)
        return toPosition;

    QTextCursor cursor(doc);
    cursor.beginEditBlock();

    // Select and extract the source fragment
    cursor.setPosition(fromStart);
    cursor.setPosition(fromEnd, QTextCursor::KeepAnchor);
    QTextDocumentFragment fragment = cursor.selection();
    cursor.removeSelectedText();

    // Adjust target position if it was after the removed text
    const int adjustedPos = toPosition > fromEnd ? toPosition - (fromEnd - fromStart) : toPosition;

    // Insert at target
    cursor.setPosition(adjustedPos);
    cursor.insertFragment(fragment);

    const int endPos = cursor.position();
    cursor.endEditBlock();

    return endPos;
}

void DocumentHandler::insertHtmlAt(int position, const QString &html)
{
    QTextDocument *doc = textDocument();
    if (!doc)
        return;

    // Pre-load any images referenced in the HTML so they render inline
    static QRegularExpression imgSrcRegex(
        QLatin1String("<img[^>]+src\\s*=\\s*[\"']([^\"']+)[\"']"),
        QRegularExpression::CaseInsensitiveOption);
    QRegularExpressionMatchIterator it = imgSrcRegex.globalMatch(html);
    while (it.hasNext()) {
        QRegularExpressionMatch match = it.next();
        const QString src = match.captured(1);
        const QUrl url(src);
        if (doc->resource(QTextDocument::ImageResource, url).isValid())
            continue;
        QImage image;
        if (url.isLocalFile())
            image.load(url.toLocalFile());
        else if (url.scheme() == QLatin1String("data")) {
            // Handle data: URIs (e.g. data:image/png;base64,...)
            const QString dataStr = src.mid(src.indexOf(QLatin1Char(',')) + 1);
            image.loadFromData(QByteArray::fromBase64(dataStr.toLatin1()));
        } else if (url.scheme() == QLatin1String("http") || url.scheme() == QLatin1String("https")) {
            // For remote images, try to load synchronously via the URL
            image.load(src);
        }
        if (!image.isNull())
            doc->addResource(QTextDocument::ImageResource, url, image);
    }

    QTextCursor cursor(doc);
    cursor.setPosition(position);
    cursor.insertHtml(html);
}

int DocumentHandler::startTextDrag()
{
    QTextCursor cursor = textCursor();
    if (!cursor.hasSelection())
        return static_cast<int>(Qt::IgnoreAction);
    return startRangeDrag(cursor.selectionStart(), cursor.selectionEnd());
}

int DocumentHandler::startRangeDrag(int start, int end)
{
    QTextDocument *doc = textDocument();
    if (!doc || start >= end)
        return static_cast<int>(Qt::IgnoreAction);

    QTextCursor cursor(doc);
    cursor.setPosition(start);
    cursor.setPosition(end, QTextCursor::KeepAnchor);

    QMimeData *mimeData = new QMimeData;
    QString plainText = cursor.selectedText();
    plainText.replace(QChar::ParagraphSeparator, QLatin1Char('\n'));
    mimeData->setText(plainText);
    mimeData->setHtml(cursor.selection().toHtml());

    QDrag *drag = new QDrag(this);
    drag->setMimeData(mimeData);

    return static_cast<int>(drag->exec(Qt::CopyAction | Qt::MoveAction, Qt::MoveAction));
}

long DocumentHandler::replaceAll(const QString &searchedText, const QString &replacementText, bool regEx)
{
    long i = 0;
    if (searchedText.length() > 0) {
        QTextCursor cursor = this->textCursor();
        cursor.movePosition(QTextCursor::End);
        setSelectionStart(cursor.position()-1);
        setSelectionEnd(cursor.position());
        QPoint range = search(searchedText, false, true, regEx, false);
        bool resultsFound = range.y() > range.x();
        if (resultsFound) {
            cursor.beginEditBlock();
            do {
                i++;
                // Select result
                cursor.setPosition(range.x());
                cursor.setPosition(range.y(), QTextCursor::KeepAnchor);
                // Replace
                cursor.removeSelectedText();
                cursor.insertText(replacementText);
                // Search again
                range = search(searchedText, false, true, regEx, false);
                resultsFound = range.y() > range.x();
            } while (resultsFound);
            cursor.endEditBlock();
        }
    }
    return i;
}

bool DocumentHandler::markersListDirty() const
{
    return _markersModel->dirty;
}

void DocumentHandler::setMarkersListClean()
{
    _markersModel->dirty = false;
}

void DocumentHandler::setMarkersListDirty()
{
    _markersModel->dirty = true;
}

// Search
QPoint DocumentHandler::search(const QString &subString, const bool next, const bool reverse, const bool regEx, const bool loop)
{
    // qDebug() << "pre" << this->cursorPosition() << this->selectionStart() << this->selectionEnd();
    QTextCursor cursor;
    if (regEx) {
        static QRegularExpression searchRegEx;
        searchRegEx.setPattern(subString);
        if (reverse)
            cursor = this->textDocument()->find(searchRegEx, this->selectionStart(), QTextDocument::FindBackward | QTextDocument::FindCaseSensitively);
        else if (next)
            cursor = this->textDocument()->find(searchRegEx, this->selectionEnd(), QTextDocument::FindCaseSensitively);
        else
            cursor = this->textDocument()->find(searchRegEx, this->selectionStart(), QTextDocument::FindCaseSensitively);
        // If no more results, go to the corresponding start position and do the search once more
        if (loop && (cursor.selectionStart() == -1 && cursor.selectionStart() == -1 && cursor.selectionEnd() == -1)) {
            if (reverse)
                cursor =
                    this->textDocument()->find(searchRegEx, textDocument()->characterCount(), QTextDocument::FindBackward | QTextDocument::FindCaseSensitively);
            else
                cursor = this->textDocument()->find(searchRegEx, 0, QTextDocument::FindCaseSensitively);
        }
    } else {
        if (reverse)
            cursor = this->textDocument()->find(subString, this->selectionStart(), QTextDocument::FindBackward);
        else if (next)
            cursor = this->textDocument()->find(subString, this->selectionEnd());
        else
            cursor = this->textDocument()->find(subString, this->selectionStart());
        // If no more results, go to the corresponding start position and do the search once more
        if (loop && (cursor.selectionStart() == -1 && cursor.selectionStart() == -1 && cursor.selectionEnd() == -1)) {
            if (reverse)
                cursor = this->textDocument()->find(subString, textDocument()->characterCount(), QTextDocument::FindBackward);
            else
                cursor = this->textDocument()->find(subString, 0);
        }
    }
    // Update cursor
    if (cursor.selectionStart() != -1) {
        this->setCursorPosition(cursor.selectionStart());
        this->setSelectionStart(cursor.selectionStart());
    }
    this->setSelectionEnd(cursor.selectionEnd());
    // qDebug() << "post" << this->cursorPosition() << this->selectionStart() << this->selectionEnd() << Qt::endl;
    // Return selection range so that it can be passed to the editor
    return QPoint(this->selectionStart(), this->selectionEnd());
}

int DocumentHandler::keySearch(int key)
{
    return _markersModel->keySearch(key, cursorPosition(), false, true);
}

// Line Height
void DocumentHandler::setLineHeight(int lineHeight)
{
    QTextCursor cursor = textCursor();
    if (cursor.isNull())
        return;
    cursor.joinPreviousEditBlock();
    cursor.select(QTextCursor::Document);
    QTextBlockFormat modifier = QTextBlockFormat();
    modifier.setLineHeight(lineHeight, QTextBlockFormat::ProportionalHeight);
    cursor.mergeBlockFormat(modifier);
    cursor.endEditBlock();
}

// Paragraph Height
void DocumentHandler::setParagraphHeight(int paragraphHeight)
{
    QTextCursor cursor = textCursor();
    if (cursor.isNull())
        return;
    cursor.joinPreviousEditBlock();
    cursor.select(QTextCursor::Document);
    QTextBlockFormat modifier = QTextBlockFormat();
    modifier.setBottomMargin(paragraphHeight);
    cursor.mergeBlockFormat(modifier);
    cursor.endEditBlock();
}

// Markers (Anchors)

void DocumentHandler::parse()
{
    struct LINE {
        QRectF rect;
        QString text;
    };

    size_t size = 1024;
    std::vector<LINE> lines;
    lines.reserve(size);

    _markersModel->clearMarkers();

    // Go through the document once
    for (QTextBlock it = this->textDocument()->begin(); it != this->textDocument()->end(); it = it.next()) {
        QTextBlock::iterator jt;

        // Navigate the document's physical layout and extract line dimensions and text. Dimensions would be used for telemetry, text would be used as a
        // reference of what to expect during speech recognition.
        for (int i = 0; i < it.layout()->lineCount(); i++) {
            LINE line;
            line.rect = it.layout()->lineAt(i).naturalTextRect();
            line.text = it.text().mid(it.layout()->lineAt(i).textStart(), it.layout()->lineAt(i).textLength());
            lines.push_back(line);
        }

        // Navigate the document's formatting and extract markers' information.
        bool lastFragmentWasAnchor = false;
        for (jt = it.begin(); !jt.atEnd(); ++jt) {
            QTextFragment currentFragment = jt.fragment();
            if (currentFragment.isValid()) {
                // Additional fragment processing would be done here...
                // Extract marker information:
                if (currentFragment.charFormat().isAnchor()) {
                    lastFragmentWasAnchor = true;
                    Marker marker;
                    marker.text = currentFragment.text();
                    marker.position = currentFragment.position();
                    marker.length = currentFragment.length();
                    marker.url = currentFragment.charFormat().anchorHref();
                    // Go through anchor names for metadata to extract using const_iterator for best performance.
                    QStringList anchorNames = currentFragment.charFormat().anchorNames();
                    QStringList::const_iterator constIterator;
                    for (constIterator = anchorNames.constBegin(); constIterator != anchorNames.constEnd(); ++constIterator) {
                        QString anchorName = (*constIterator).toUtf8().constData();
                        // Assign input key
                        if (anchorName.startsWith(QLatin1String("key_"))) {
                            marker.key = QStringView(anchorName).mid(4).toInt();
                            QKeySequence seq = QKeySequence(marker.key);
                            marker.keyLetter = seq.toString();
                        }
                        // Assign request type
                        else if (anchorName.startsWith(QLatin1String("req_")))
                            // If invalid, default to 0 (GET)
                            marker.requestType =
                                QStringView(anchorName).mid(4).toInt(); // GET request by default  // Dev: Cast to enumerator to improve readability
                        //                         qDebug() << anchorName;
                    }
                    _markersModel->appendMarker(marker);
                }
                else {
                    if (lastFragmentWasAnchor && currentFragment.charFormat().underlineStyle()==QTextCharFormat::SingleUnderline) {
                        _markersModel->extendLastMarker(currentFragment.text());
                        lastFragmentWasAnchor = false;
                    }
                }
            }
        }
    }
    // Set markers list as clean
    this->setMarkersListClean();

#ifdef QT_DEBUG
    // Output results to terminal, only in debug compilation.
    //     qDebug() << "- Lines (" << lines.size() << ") -";
    //     for (unsigned long i=0; i<lines.size(); i++)
    //         qDebug() << lines.at(i).rect << lines.at(i).text;

    //     qDebug() << "- Markers (" << this->_markersModel->rowCount() << ") -";
    for (int i = 0; i < this->_markersModel->rowCount(); i++) {
        //         qDebug() << this->_markersModel.data(i, 0);
        // qDebug() << this->_markersModel.get(i).position << this->_markersModel.get(i).text << this->_markersModel.get(i).names;
        // qDebug() << anchors.at(i).position() << anchors.at(i).text() << anchors.at(i).charFormat().anchorNames();
        // qDebug() << i;
    }
#endif
}

Marker DocumentHandler::nextMarker(quint64 position)
{
    //     if (this->_markersModel->rowCount()==0)
    if (markersListDirty())
        parse();
    return _markersModel->nextMarker(position);
}

Marker DocumentHandler::previousMarker(quint64 position)
{
    //     if (this->_markersModel->rowCount()==0)
    if (markersListDirty())
        parse();
    return _markersModel->previousMarker(position);
}

void DocumentHandler::insertImageAt(int position, const QUrl &imageUrl)
{
    QTextDocument *doc = textDocument();
    if (!doc)
        return;

    const QString src = imageUrl.isLocalFile() ? imageUrl.toLocalFile() : imageUrl.toString();

    // Load the image and add it as a resource so it renders
    QImage image(src);
    if (image.isNull()) {
        // QImage can't load remote URLs; download the image first
        if (!imageUrl.isLocalFile() && (imageUrl.scheme() == QLatin1String("http") || imageUrl.scheme() == QLatin1String("https"))) {
            auto *nam = new QNetworkAccessManager(this);
            QNetworkRequest request(imageUrl);
            request.setAttribute(QNetworkRequest::RedirectPolicyAttribute, true);
            QNetworkReply *reply = nam->get(request);
            connect(reply, &QNetworkReply::finished, this, [this, reply, nam, position, imageUrl]() {
                reply->deleteLater();
                nam->deleteLater();
                if (reply->error() != QNetworkReply::NoError)
                    return;
                QImage downloadedImage;
                downloadedImage.loadFromData(reply->readAll());
                if (downloadedImage.isNull())
                    return;
                QTextDocument *doc = textDocument();
                if (!doc)
                    return;
                const QString src = imageUrl.toString();
                doc->addResource(QTextDocument::ImageResource, imageUrl, downloadedImage);
                QTextImageFormat imageFormat;
                imageFormat.setName(src);
                imageFormat.setWidth(downloadedImage.width());
                imageFormat.setHeight(downloadedImage.height());
                QTextCursor cursor(doc);
                cursor.setPosition(position);
                cursor.insertImage(imageFormat);
            });
        }
        return;
    }
    doc->addResource(QTextDocument::ImageResource, imageUrl, image);

    QTextImageFormat imageFormat;
    imageFormat.setName(src);
    imageFormat.setWidth(image.width());
    imageFormat.setHeight(image.height());

    QTextCursor cursor(doc);
    cursor.setPosition(position);
    cursor.insertImage(imageFormat);
}

QVariantMap DocumentHandler::imageAt(int position) const
{
    QVariantMap result;
    QTextDocument *doc = textDocument();
    if (!doc)
        return result;

    QTextCursor cursor(doc);
    cursor.setPosition(position);
    cursor.setPosition(position + 1, QTextCursor::KeepAnchor);

    QTextCharFormat fmt = cursor.charFormat();
    if (fmt.isImageFormat()) {
        QTextImageFormat imgFmt = fmt.toImageFormat();
        qreal w = imgFmt.width();
        qreal h = imgFmt.height();
        // If dimensions are not set, get the natural size from the resource
        if (w <= 0 || h <= 0) {
            QVariant res = doc->resource(QTextDocument::ImageResource, QUrl(imgFmt.name()));
            if (res.canConvert<QImage>()) {
                QImage img = res.value<QImage>();
                if (w <= 0) w = img.width();
                if (h <= 0) h = img.height();
            }
        }
        result[QStringLiteral("source")] = imgFmt.name();
        result[QStringLiteral("width")] = w;
        result[QStringLiteral("height")] = h;
        result[QStringLiteral("position")] = position;
    }
    return result;
}

QVariantMap DocumentHandler::imageRect(int position) const
{
    QVariantMap result;
    QTextDocument *doc = textDocument();
    if (!doc)
        return result;

    QTextCursor cursor(doc);
    cursor.setPosition(position);
    cursor.setPosition(position + 1, QTextCursor::KeepAnchor);

    QTextCharFormat fmt = cursor.charFormat();
    if (!fmt.isImageFormat())
        return result;

    QTextBlock block = doc->findBlock(position);
    if (!block.isValid())
        return result;

    QAbstractTextDocumentLayout *layout = doc->documentLayout();
    QRectF blockRect = layout->blockBoundingRect(block);

    int posInBlock = position - block.position();
    QTextLayout *textLayout = block.layout();
    QTextLine line = textLayout->lineForTextPosition(posInBlock);
    if (!line.isValid())
        return result;

    qreal x1 = line.cursorToX(posInBlock);
    qreal x2 = line.cursorToX(posInBlock + 1);
    qreal imgWidth = qAbs(x2 - x1);

    // Get the actual image height from the format or the resource, not line.height()
    // which includes line spacing and may be taller than the image itself.
    QTextImageFormat imgFmt = fmt.toImageFormat();
    qreal imgHeight = imgFmt.height();
    if (imgHeight <= 0) {
        QVariant res = doc->resource(QTextDocument::ImageResource, QUrl(imgFmt.name()));
        if (res.canConvert<QImage>()) {
            QImage img = res.value<QImage>();
            if (imgFmt.width() > 0 && img.width() > 0)
                imgHeight = img.height() * (imgWidth / img.width());
            else
                imgHeight = img.height();
        }
    }
    // If format has explicit height but we computed width from layout, prefer layout width
    // but if format also has explicit width, scale the height proportionally
    if (imgHeight > 0 && imgFmt.width() > 0 && qAbs(imgFmt.width() - imgWidth) > 1)
        imgHeight = imgHeight * (imgWidth / imgFmt.width());

    // If we still don't have a valid height, fall back to line height
    if (imgHeight <= 0)
        imgHeight = line.height();

    // cursorToX returns x relative to the line origin; add line.x() to get block-relative coords
    qreal lineTop = blockRect.y() + line.y();
    // Inline images are baseline-aligned: the image bottom sits at the line's ascent
    qreal imgY = lineTop + line.ascent() - imgHeight;

    Qt::Alignment blockAlign = block.blockFormat().alignment();
    int align = 0; // 0=left, 1=right, 2=center
    if (blockAlign & Qt::AlignRight)
        align = 1;
    else if (blockAlign & Qt::AlignHCenter)
        align = 2;

    result[QStringLiteral("x")] = blockRect.x() + line.x() + qMin(x1, x2);
    result[QStringLiteral("y")] = imgY;
    result[QStringLiteral("width")] = imgWidth;
    result[QStringLiteral("height")] = imgHeight;
    result[QStringLiteral("ascent")] = line.ascent();
    result[QStringLiteral("alignment")] = align;
    return result;
}

void DocumentHandler::resizeImage(int position, qreal width, qreal height)
{
    QTextDocument *doc = textDocument();
    if (!doc)
        return;

    QTextCursor cursor(doc);
    cursor.setPosition(position);
    cursor.setPosition(position + 1, QTextCursor::KeepAnchor);

    QTextCharFormat fmt = cursor.charFormat();
    if (!fmt.isImageFormat())
        return;

    QTextImageFormat imgFmt = fmt.toImageFormat();
    imgFmt.setWidth(width);
    imgFmt.setHeight(height);
    cursor.setCharFormat(imgFmt);
}

bool DocumentHandler::preventSleep(bool prevent)
{
#if defined(Q_OS_ANDROID)
    // Use Qt 6 JNI API to toggle FLAG_KEEP_SCREEN_ON on the Android window.
    // This must run on the Android UI thread.
    const jint FLAG_KEEP_SCREEN_ON = 128;
    QNativeInterface::QAndroidApplication::runOnAndroidMainThread([prevent, FLAG_KEEP_SCREEN_ON]() {
        QJniObject activity = QNativeInterface::QAndroidApplication::context();
        if (activity.isValid()) {
            QJniObject window = activity.callObjectMethod("getWindow", "()Landroid/view/Window;");
            if (window.isValid()) {
                if (prevent)
                    window.callMethod<void>("addFlags", "(I)V", FLAG_KEEP_SCREEN_ON);
                else
                    window.callMethod<void>("clearFlags", "(I)V", FLAG_KEEP_SCREEN_ON);
            }
        }
    });
    return prevent;
#elif defined(Q_OS_WINDOWS)
    // Ask Windows to keep the system awake and the display on while prompting.
    // ES_CONTINUOUS makes the request stay in effect until it is cleared; without
    // it, the other flags would only reset the idle timers once.
    // The execution state belongs to the calling thread and is discarded when that
    // thread ends, so this must always be called from the same thread. Being
    // Q_INVOKABLE, it runs on the GUI thread.
    const EXECUTION_STATE requested = prevent ? (ES_CONTINUOUS | ES_SYSTEM_REQUIRED | ES_DISPLAY_REQUIRED) : ES_CONTINUOUS;
    if (SetThreadExecutionState(requested) == 0) {
        qWarning() << "Could not change the system's sleep prevention state.";
        return false;
    }
    return prevent;
#elif defined(DBUS_ENABLED)
    if (prevent)
        return inhibitSleep();
    releaseSleepInhibition();
    return false;
#elif defined(Q_OS_IOS)
    // To be implemented...
    return false & prevent;
#else
    // Not implemented for this operating system.
    return false & prevent;
#endif
}

#ifdef DBUS_ENABLED
// Keep D-Bus calls from freezing the GUI thread for long if a service stops responding
static const int sleepInhibitionTimeout = 3000;

bool DocumentHandler::inhibitSleep()
{
    // Prompter requests this on every state it goes through before prompting; hold a single inhibition.
    if (m_sleepInhibitor != SleepInhibitor::None)
        return true;

    QDBusConnection bus = QDBusConnection::sessionBus();
    if (!bus.isConnected()) {
        qWarning() << "Could not prevent sleep: no D-Bus session bus.";
        return false;
    }
    const QString appName = QGuiApplication::applicationDisplayName();
    const QString reason = tr("Prompting started at least once");

    // Services release inhibitions held by a client that disconnects from the bus, so the system
    // cannot be left unable to sleep if QPrompt were to crash.

    // KDE Plasma: inhibit both sleep and screen locking with a single request, so that the
    // "Power and Battery" applet reports "QPrompt is blocking sleep and screen locking."
    // Neither freedesktop interface does that on its own: org.freedesktop.ScreenSaver only blocks
    // screen locking and org.freedesktop.PowerManagement.Inhibit only blocks sleep, while the
    // portal's requests aren't attributed to an application name when not sandboxed.
    {
        // PowerDevil's PolicyAgent::RequiredPolicy flags
        const uint InterruptSession = 1;
        const uint ChangeScreenSettings = 4;
        QDBusMessage message = QDBusMessage::createMethodCall(QStringLiteral("org.kde.Solid.PowerManagement.PolicyAgent"),
                                                              QStringLiteral("/org/kde/Solid/PowerManagement/PolicyAgent"),
                                                              QStringLiteral("org.kde.Solid.PowerManagement.PolicyAgent"),
                                                              QStringLiteral("AddInhibition"));
        message << (InterruptSession | ChangeScreenSettings) << appName << reason;
        const QDBusReply<uint> reply = bus.call(message, QDBus::Block, sleepInhibitionTimeout);
        if (reply.isValid()) {
            m_sleepInhibitionCookie = reply.value();
            m_sleepInhibitor = SleepInhibitor::KdePolicyAgent;
            return true;
        }
    }

    // XDG Desktop Portal: works on other desktops and from within Flatpak and Snap sandboxes
    {
        // org.freedesktop.portal.Inhibit flags
        const uint Suspend = 4;
        const uint Idle = 8;
        QDBusMessage message = QDBusMessage::createMethodCall(QStringLiteral("org.freedesktop.portal.Desktop"),
                                                              QStringLiteral("/org/freedesktop/portal/desktop"),
                                                              QStringLiteral("org.freedesktop.portal.Inhibit"),
                                                              QStringLiteral("Inhibit"));
        const QVariantMap options{{QStringLiteral("reason"), reason}};
        message << QString() << (Suspend | Idle) << options;
        const QDBusReply<QDBusObjectPath> reply = bus.call(message, QDBus::Block, sleepInhibitionTimeout);
        if (reply.isValid()) {
            // The inhibition lasts until the returned request object is closed
            m_sleepInhibitionHandle = reply.value().path();
            m_sleepInhibitor = SleepInhibitor::Portal;
            return true;
        }
    }

    // Screen savers that implement the freedesktop interface; these also prevent sleep due to inactivity
    {
        QDBusMessage message = QDBusMessage::createMethodCall(QStringLiteral("org.freedesktop.ScreenSaver"),
                                                              QStringLiteral("/org/freedesktop/ScreenSaver"),
                                                              QStringLiteral("org.freedesktop.ScreenSaver"),
                                                              QStringLiteral("Inhibit"));
        message << appName << reason;
        const QDBusReply<uint> reply = bus.call(message, QDBus::Block, sleepInhibitionTimeout);
        if (reply.isValid()) {
            m_sleepInhibitionCookie = reply.value();
            m_sleepInhibitor = SleepInhibitor::ScreenSaver;
            return true;
        }
        qWarning() << "Could not prevent sleep:" << reply.error().message();
    }
    return false;
}

void DocumentHandler::releaseSleepInhibition()
{
    QDBusMessage message;
    switch (m_sleepInhibitor) {
    case SleepInhibitor::None:
        return;
    case SleepInhibitor::KdePolicyAgent:
        message = QDBusMessage::createMethodCall(QStringLiteral("org.kde.Solid.PowerManagement.PolicyAgent"),
                                                 QStringLiteral("/org/kde/Solid/PowerManagement/PolicyAgent"),
                                                 QStringLiteral("org.kde.Solid.PowerManagement.PolicyAgent"),
                                                 QStringLiteral("ReleaseInhibition"));
        message << m_sleepInhibitionCookie;
        break;
    case SleepInhibitor::Portal:
        message = QDBusMessage::createMethodCall(QStringLiteral("org.freedesktop.portal.Desktop"),
                                                 m_sleepInhibitionHandle,
                                                 QStringLiteral("org.freedesktop.portal.Request"),
                                                 QStringLiteral("Close"));
        break;
    case SleepInhibitor::ScreenSaver:
        message = QDBusMessage::createMethodCall(QStringLiteral("org.freedesktop.ScreenSaver"),
                                                 QStringLiteral("/org/freedesktop/ScreenSaver"),
                                                 QStringLiteral("org.freedesktop.ScreenSaver"),
                                                 QStringLiteral("UnInhibit"));
        message << m_sleepInhibitionCookie;
        break;
    }
    // No reply is needed. Should this not get delivered while quitting, the service will still
    // release the inhibition once QPrompt disconnects from the bus.
    QDBusConnection::sessionBus().send(message);
    m_sleepInhibitor = SleepInhibitor::None;
    m_sleepInhibitionCookie = 0;
    m_sleepInhibitionHandle.clear();
}
#endif
