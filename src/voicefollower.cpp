#include "voicefollower.h"

#include <QAudioFormat>
#include <QAudioSource>
#include <QJsonDocument>
#include <QJsonObject>
#include <QMediaDevices>
#include <cmath>
#include <vosk_api.h>

namespace {
constexpr int SAMPLE_RATE_HZ = 16000;
constexpr int VOSK_LOG_LEVEL_QUIET = -1;
constexpr int AUDIO_BUFFER_BYTES = 3200;     // 100 ms a 16 kHz mono 16 bit: risposta più rapida
constexpr int VOICE_RMS_THRESHOLD = 700;     // sopra questo livello (su 32767) sto parlando
constexpr int SILENCE_HOLD_MS = 600;         // silenzio da attendere prima di fermare lo scorrimento
} // namespace

VoiceFollower::VoiceFollower(const QString &modelPath, QObject *parent)
    : QObject(parent)
    , m_modelPath(modelPath)
{
}

VoiceFollower::~VoiceFollower()
{
    stop();
    if (m_model)
        vosk_model_free(m_model);
}

void VoiceFollower::preload()
{
    if (m_model)
        return;
    vosk_set_log_level(VOSK_LOG_LEVEL_QUIET);
    m_model = vosk_model_new(m_modelPath.toUtf8().constData());
    if (!m_model)
        Q_EMIT failed(QStringLiteral("Modello Vosk non trovato: ") + m_modelPath);
}

void VoiceFollower::start()
{
    if (m_source)
        return;
    preload();
    if (!m_model)
        return;
    QAudioDevice device = QMediaDevices::defaultAudioInput();
    if (!m_deviceId.isEmpty()) {
        for (const QAudioDevice &candidate : QMediaDevices::audioInputs()) {
            if (candidate.id() == m_deviceId) {
                device = candidate;
                break;
            }
        }
    }
    if (device.isNull()) {
        Q_EMIT failed(QStringLiteral("Nessun microfono disponibile"));
        return;
    }
    QAudioFormat format;
    format.setSampleRate(SAMPLE_RATE_HZ);
    format.setChannelCount(1);
    format.setSampleFormat(QAudioFormat::Int16);
    if (!device.isFormatSupported(format)) {
        Q_EMIT failed(QStringLiteral("Il microfono non supporta 16 kHz mono"));
        return;
    }
    m_recognizer = vosk_recognizer_new(m_model, float(SAMPLE_RATE_HZ));
    m_source = new QAudioSource(device, format, this);
    m_source->setBufferSize(AUDIO_BUFFER_BYTES);
    m_sinceVoice.invalidate();
    m_speaking = false;
    m_io = m_source->start(); // il dispositivo di sistema è condiviso (PipeWire): OBS può usarlo insieme
    connect(m_io, &QIODevice::readyRead, this, &VoiceFollower::onAudioReady);
}

void VoiceFollower::setDevice(const QByteArray &id)
{
    m_deviceId = id;
}

void VoiceFollower::stop()
{
    if (m_source) {
        m_source->stop();
        delete m_source;
        m_source = nullptr;
        m_io = nullptr;
    }
    if (m_recognizer) {
        vosk_recognizer_free(m_recognizer);
        m_recognizer = nullptr;
    }
    if (m_speaking) {
        m_speaking = false;
        Q_EMIT speakingChanged(false);
    }
}

void VoiceFollower::onAudioReady()
{
    if (!m_io || !m_recognizer)
        return;
    const QByteArray data = m_io->readAll();
    if (data.isEmpty())
        return;
    // Livello del segnale (RMS) per sapere se stai parlando.
    const auto *samples = reinterpret_cast<const qint16 *>(data.constData());
    const int count = int(data.size() / 2);
    double sum = 0;
    for (int i = 0; i < count; ++i)
        sum += double(samples[i]) * double(samples[i]);
    const double rms = count ? std::sqrt(sum / count) : 0.0;
    if (rms > VOICE_RMS_THRESHOLD)
        m_sinceVoice.restart();
    const bool nowSpeaking = m_sinceVoice.isValid() && m_sinceVoice.elapsed() < SILENCE_HOLD_MS;
    if (nowSpeaking != m_speaking) {
        m_speaking = nowSpeaking;
        Q_EMIT speakingChanged(m_speaking);
    }
    const bool sentenceEnded = vosk_recognizer_accept_waveform(m_recognizer, data.constData(), int(data.size())) != 0;
    const QByteArray json = QByteArray(sentenceEnded ? vosk_recognizer_result(m_recognizer) : vosk_recognizer_partial_result(m_recognizer));
    const QJsonObject object = QJsonDocument::fromJson(json).object();
    const QString text = object.value(sentenceEnded ? QStringLiteral("text") : QStringLiteral("partial")).toString();
    if (!text.isEmpty())
        Q_EMIT heard(text, sentenceEnded);
}
