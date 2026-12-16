/****************************************************************************
 **
 ** QPrompt
 ** Copyright (C) 2020-2025 Javier O. Cordero Pérez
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

#pragma once

#include <QFileSystemWatcher>
#include <QNetworkAccessManager>
#include <QObject>
#include <QQmlEngine>
#include <QTemporaryFile>
#include <QUrl>

#include "markersmodel.h"
#if !(defined(Q_OS_ANDROID) || defined(Q_OS_IOS) || defined(Q_OS_WASM) || defined(Q_OS_WATCHOS))
#include "systemfontchooserdialog.h"
#endif
#ifdef HUNSPELL_ENABLED
#include <memory>
class SpellChecker;
class SpellHighlighter;
#endif
#include <QFont>
#include <QQuickTextDocument>
#include <QSyntaxHighlighter>
#include <QThread>
#include "voicematch.h"
#include <QTextCursor>
#include <QTextDocument>

QT_BEGIN_NAMESPACE

class DocumentHandler : public QObject
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(QQuickTextDocument *document READ document WRITE setDocument NOTIFY documentChanged)
    Q_PROPERTY(int cursorPosition READ cursorPosition WRITE setCursorPosition NOTIFY cursorPositionChanged)
    Q_PROPERTY(bool karaokeEnabled READ karaokeEnabled WRITE setKaraokeEnabled NOTIFY karaokeEnabledChanged)
    Q_PROPERTY(int karaokePosition READ karaokePosition WRITE setKaraokePosition NOTIFY karaokePositionChanged)
    Q_PROPERTY(bool voiceListening READ voiceListening WRITE setVoiceListening NOTIFY voiceListeningChanged)
    Q_PROPERTY(int voicePosition READ voicePosition NOTIFY voicePositionChanged)
    Q_PROPERTY(bool voiceSpeaking READ voiceSpeaking NOTIFY voiceSpeakingChanged)
    Q_PROPERTY(QString voiceInputId READ voiceInputId WRITE setVoiceInputId NOTIFY voiceInputIdChanged)
    Q_PROPERTY(int selectionStart READ selectionStart WRITE setSelectionStart NOTIFY selectionStartChanged)
    Q_PROPERTY(int selectionEnd READ selectionEnd WRITE setSelectionEnd NOTIFY selectionEndChanged)

    Q_PROPERTY(QColor textColor READ textColor WRITE setTextColor NOTIFY textColorChanged)
    Q_PROPERTY(QColor textBackground READ textBackground WRITE setTextBackground NOTIFY textBackgroundChanged)
    Q_PROPERTY(QString fontFamily READ fontFamily WRITE setFontFamily NOTIFY fontFamilyChanged)
    Q_PROPERTY(Qt::Alignment alignment READ alignment WRITE setAlignment NOTIFY alignmentChanged)

    Q_PROPERTY(bool bold READ bold WRITE setBold NOTIFY boldChanged)
    Q_PROPERTY(bool italic READ italic WRITE setItalic NOTIFY italicChanged)
    Q_PROPERTY(bool underline READ underline WRITE setUnderline NOTIFY underlineChanged)
    Q_PROPERTY(bool strike READ strike WRITE setStrike NOTIFY strikeChanged)
    Q_PROPERTY(bool subscript READ subscript WRITE setSubscript NOTIFY verticalAlignmentChanged)
    Q_PROPERTY(bool superscript READ superscript WRITE setSuperscript NOTIFY verticalAlignmentChanged)
    Q_PROPERTY(int fontCapitalization READ fontCapitalization WRITE setFontCapitalization NOTIFY fontCapitalizationChanged)
    Q_PROPERTY(bool selectionIsLowerCase READ selectionIsLowerCase NOTIFY fontCapitalizationChanged)
    Q_PROPERTY(bool autoReload READ autoReload WRITE setAutoReload NOTIFY autoReloadChanged)
    Q_PROPERTY(bool comesFromNetwork READ documentComesFromNetwork NOTIFY documentComesFromNetworkChanged)

    Q_PROPERTY(bool regularMarker READ regularMarker WRITE setMarker NOTIFY markerChanged)
    Q_PROPERTY(bool namedMarker READ namedMarker NOTIFY markerChanged)

    Q_PROPERTY(int fontSize READ fontSize WRITE setFontSize NOTIFY fontSizeChanged)

    Q_PROPERTY(QString fileName READ fileName NOTIFY fileUrlChanged)
    Q_PROPERTY(QString fileType READ fileType NOTIFY fileUrlChanged)
    Q_PROPERTY(QUrl fileUrl READ fileUrl NOTIFY fileUrlChanged)

    Q_PROPERTY(bool modified READ modified WRITE setModified NOTIFY modifiedChanged)

    Q_PROPERTY(bool spellCheckEnabled READ spellCheckEnabled WRITE setSpellCheckEnabled NOTIFY spellCheckEnabledChanged)
    Q_PROPERTY(QString spellCheckLanguage READ spellCheckLanguage WRITE setSpellCheckLanguage NOTIFY spellCheckLanguageChanged)
    Q_PROPERTY(QStringList spellCheckLanguages READ spellCheckLanguages WRITE setSpellCheckLanguages NOTIFY spellCheckLanguagesChanged)
    Q_PROPERTY(QStringList availableDictionaries READ availableDictionaries NOTIFY availableDictionariesChanged)
    Q_PROPERTY(QStringList customWords READ customWords NOTIFY customWordsChanged)

    //     Q_PROPERTY(MarkersModel* markers READ markers CONSTANT STORED false)

public:
    explicit DocumentHandler(QObject *parent = nullptr);
    ~DocumentHandler();

    QQuickTextDocument *document() const;
    void setDocument(QQuickTextDocument *document);

    int cursorPosition() const;
    void setCursorPosition(int position);

    int selectionStart() const;
    void setSelectionStart(int position);

    int selectionEnd() const;
    void setSelectionEnd(int position);

    QString fontFamily() const;
    void setFontFamily(const QString &family);

    QColor textColor() const;
    Q_INVOKABLE void setTextColor(const QColor &color);

    QColor textBackground() const;
    Q_INVOKABLE void setTextBackground(const QColor &color);

    Qt::Alignment alignment() const;
    void setAlignment(Qt::Alignment alignment);

    bool bold() const;
    void setBold(bool bold);

    bool italic() const;
    void setItalic(bool italic);

    bool underline() const;
    void setUnderline(bool underline);

    bool strike() const;
    void setStrike(bool strike);

    bool subscript() const;
    void setSubscript(bool subscript);

    bool superscript() const;
    void setSuperscript(bool superscript);

    int fontCapitalization() const;
    void setFontCapitalization(int capitalization);

    bool selectionIsLowerCase() const;

    bool autoReload() const;
    void setAutoReload(bool enable);

    bool documentComesFromNetwork() const;
    void setDocumentComesFromNetwork(bool comesFromNetwork);

    int fontSize() const;
    void setFontSize(int size);

    QString fileName() const;
    QString fileType() const;
    QUrl fileUrl() const;

    bool modified() const;
    void setModified(bool m);

    bool regularMarker() const;
    bool namedMarker() const;
    bool markersListDirty() const;
    void setMarker(bool marker);
    Q_INVOKABLE void setKeyMarker(QString keyCode);
    Q_INVOKABLE QString getMarkerKey();
    Q_INVOKABLE void setMarkerHref(QString href);
    Q_INVOKABLE QString getMarkerHref();

    //     MarkersModel *markers() const;
    Q_INVOKABLE MarkersModel *markers() const;
    Q_INVOKABLE Marker previousMarker(quint64 position);
    Q_INVOKABLE Marker nextMarker(quint64 position);
    Q_INVOKABLE void setLineHeight(int lineHeight);
    Q_INVOKABLE void setParagraphHeight(int paragraphHeight);

    Q_INVOKABLE void paste(bool withoutFormating);
    Q_INVOKABLE void paste();
    Q_INVOKABLE void formatForReading();
    // API esterna: sostituisce (o aggiunge a) il testo dello script, con formattazione per la lettura opzionale.
    Q_INVOKABLE void setScriptText(const QString &text, bool append, bool format);
    Q_INVOKABLE QString lineAt(int position) const;
    Q_INVOKABLE QString lastVoiceText() const { return m_voiceLastText; }
    void formatRangeForReading(int start, int end);
    bool karaokeEnabled() const { return m_karaokeEnabled; }
    void setKaraokeEnabled(bool enabled);
    int karaokePosition() const { return m_karaokePosition; }
    void setKaraokePosition(int position);
    Q_INVOKABLE void preloadVoice();
    // Microfoni disponibili: lista di {id, name}; id vuoto = predefinito di sistema.
    Q_INVOKABLE QVariantList voiceInputs() const;
    QString voiceInputId() const { return m_voiceInputId; }
    void setVoiceInputId(const QString &id);
    bool voiceListening() const { return m_voiceListening; }
    void setVoiceListening(bool listening);
    int voicePosition() const { return m_voicePosition; }
    bool voiceSpeaking() const { return m_voiceSpeaking; }
    Q_INVOKABLE QPoint replaceSelected(QString text);
    Q_INVOKABLE long replaceAll(const QString &searchedText, const QString &replacementText, bool regEx);
    Q_INVOKABLE QString selectedHtml() const;
    Q_INVOKABLE int moveText(int fromStart, int fromEnd, int toPosition);
    Q_INVOKABLE void insertHtmlAt(int position, const QString &html);
    Q_INVOKABLE int startTextDrag();
    Q_INVOKABLE int startRangeDrag(int start, int end);
    Q_INVOKABLE void parse();
    Q_INVOKABLE QString filterHtml(QString html, bool ignoreBlackTextColor);

    // Search
    Q_INVOKABLE QPoint search(const QString &subString, const bool next = false, const bool reverse = false, const bool regEx = false, bool loop = true);
    Q_INVOKABLE int keySearch(int key);

    Q_INVOKABLE bool preventSleep(bool prevent);

    Q_INVOKABLE void insertImageAt(int position, const QUrl &imageUrl);
    Q_INVOKABLE QVariantMap imageAt(int position) const;
    Q_INVOKABLE QVariantMap imageRect(int position) const;
    Q_INVOKABLE void resizeImage(int position, qreal width, qreal height);

#if !(defined(Q_OS_ANDROID) || defined(Q_OS_IOS) || defined(Q_OS_WASM) || defined(Q_OS_WATCHOS))
    Q_INVOKABLE bool showFontDialog();
#endif

    Q_INVOKABLE QString toHtml() const;

    Q_INVOKABLE void loadFromNetwork(const QUrl &url);

    bool spellCheckEnabled() const;
    void setSpellCheckEnabled(bool enabled);
    QString spellCheckLanguage() const;
    void setSpellCheckLanguage(const QString &language);
    QStringList spellCheckLanguages() const;
    void setSpellCheckLanguages(const QStringList &languages);
    QStringList availableDictionaries() const;
    QStringList customWords() const;
    Q_INVOKABLE QStringList spellCheckSuggestions(int position) const;
    Q_INVOKABLE QVariantMap spellCheckInfoAt(int position) const;
    Q_INVOKABLE void replaceRange(int start, int end, const QString &replacement);
    Q_INVOKABLE void addToDictionary(const QString &word);
    Q_INVOKABLE bool addCustomWord(const QString &word);
    Q_INVOKABLE bool removeCustomWord(const QString &word);
    Q_INVOKABLE bool removeCustomWords(const QStringList &words);
    Q_INVOKABLE QString dictionaryDisplayName(const QString &code) const;

public Q_SLOTS:
    void loadFromNetworkFinihed();
    void load(const QUrl &fileUrl);
    void reload(const QString &fileUrl);
    void saveAs(const QUrl &fileUrl);
    void save();
    void setMarkersListClean();
    void setMarkersListDirty();

Q_SIGNALS:
    void aboutToReload();
    void documentChanged();
    void cursorPositionChanged();
    void karaokeEnabledChanged();
    void karaokePositionChanged();
    void voiceListeningChanged();
    void voicePositionChanged();
    void voiceSpeakingChanged();
    void voiceInputIdChanged();
    void voiceFailed(const QString &reason);
    void selectionStartChanged();
    void selectionEndChanged();

    void fontFamilyChanged(QString);
    void textColorChanged();
    void textBackgroundChanged();
    void alignmentChanged();

    void boldChanged();
    void italicChanged();
    void underlineChanged();
    void strikeChanged();
    void verticalAlignmentChanged();
    void fontCapitalizationChanged();
    void autoReloadChanged();
    void documentComesFromNetworkChanged();

    void markerChanged();

    void fontSizeChanged();

    void textChanged();
    void fileUrlChanged();

    void loaded(Qt::TextFormat format);
    void error(const QString &message);

    void modifiedChanged();

    void spellCheckEnabledChanged();
    void spellCheckLanguageChanged();
    void spellCheckLanguagesChanged();
    void availableDictionariesChanged();
    void customWordsChanged();

private:
    void reset();
    QTextCursor textCursor() const;
    QTextDocument *textDocument() const;
    void unblockFileWatcher();
    void mergeFormatOnWordOrSelection(const QTextCharFormat &format);

    enum ImportFormat { NONE, PDF, ODT, DOCX, DOC, RTF, ABW, EPUB, MOBI, AZW, PAGES, PAGESX };
    void updateContents(const QString &text, Qt::TextFormat format);
#if !(defined(Q_OS_ANDROID) || defined(Q_OS_IOS) || defined(Q_OS_WASM) || defined(Q_OS_WATCHOS))
    QString import(const QString &fileName, ImportFormat);
#endif

    QQuickTextDocument *m_document;

    bool m_autoReload;
    bool m_reloading;
    bool m_documentComesFromNetwork;
    int m_cursorPosition;
    int m_selectionStart;
    int m_selectionEnd;

    MarkersModel *_markersModel;
    QFileSystemWatcher *_fileSystemWatcher;

#if !(defined(Q_OS_ANDROID) || defined(Q_OS_IOS) || defined(Q_OS_WASM) || defined(Q_OS_WATCHOS))
    SystemFontChooserDialog *m_fontDialog;
#endif
    QFont m_font;
    QUrl m_fileUrl;
    QString pdf_importer;
    QNetworkAccessManager *m_network;
    QNetworkReply *m_reply;
    QTemporaryFile *m_cache;

#ifdef HUNSPELL_ENABLED
    std::unique_ptr<SpellChecker> m_spellChecker;
    std::unique_ptr<SpellHighlighter> m_spellHighlighter;
    std::unique_ptr<QSyntaxHighlighter> m_karaokeHighlighter;
    bool m_karaokeEnabled = false;
    int m_karaokePosition = 0;
    int m_karaokeBlock = -1;
    // Scorrimento a voce: il microfono è acceso solo mentre il teleprompter è in marcia.
    QThread m_voiceThread;
    QObject *m_voice = nullptr;
    VoiceMatch::Matcher m_voiceMatcher;
    QList<int> m_voiceWordPositions;
    QList<int> m_voiceWordBlocks; // numero di riga (blocco) di ogni parola dello script
    bool m_voiceListening = false;
    QString m_voiceInputId; // id del microfono scelto (esadecimale), vuoto = predefinito
    int m_voicePosition = 0;
    bool m_voiceSpeaking = false;
    int m_voiceLastIndex = -1; // ultima parola dello script riconosciuta
    QString m_voiceLastText;   // ultimo testo sentito dal microfono
    void advanceVoiceLineIfDone();
    void onVoiceHeard(const QString &text, bool isFinal);
    void ensureVoiceFollower();
    bool m_spellCheckEnabled = true;
#endif

#ifdef DBUS_ENABLED
    // D-Bus service currently holding QPrompt's sleep inhibition, if any
    enum class SleepInhibitor { None, KdePolicyAgent, Portal, ScreenSaver };
    bool inhibitSleep();
    void releaseSleepInhibition();
    SleepInhibitor m_sleepInhibitor = SleepInhibitor::None;
    uint m_sleepInhibitionCookie = 0;
    QString m_sleepInhibitionHandle;
#endif
};
QT_END_NAMESPACE
