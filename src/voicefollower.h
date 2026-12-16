#pragma once
// Ascolta il microfono predefinito e trascrive in tempo reale con Vosk (offline).
// Vive in un thread suo: il riconoscimento non blocca l'interfaccia.
#include <QByteArray>
#include <QObject>
#include <QElapsedTimer>
#include <QString>

class QAudioSource;
class QIODevice;
struct VoskModel;
struct VoskRecognizer;

class VoiceFollower : public QObject
{
    Q_OBJECT
public:
    explicit VoiceFollower(const QString &modelPath, QObject *parent = nullptr);
    ~VoiceFollower() override;

public Q_SLOTS:
    void preload(); // carica il modello in anticipo (richiede alcuni secondi)
    void start();
    void stop();
    void setDevice(const QByteArray &id); // microfono scelto; vuoto = predefinito di sistema

Q_SIGNALS:
    // Testo riconosciuto: parziale mentre parli, definitivo a fine frase.
    void heard(const QString &text, bool isFinal);
    void failed(const QString &reason);
    // true mentre parli, false dopo una breve pausa di silenzio.
    void speakingChanged(bool speaking);

private Q_SLOTS:
    void onAudioReady();

private:
    QString m_modelPath;
    QByteArray m_deviceId;
    VoskModel *m_model = nullptr;
    VoskRecognizer *m_recognizer = nullptr;
    QAudioSource *m_source = nullptr;
    QIODevice *m_io = nullptr;
    QElapsedTimer m_sinceVoice;
    bool m_speaking = false;
};
