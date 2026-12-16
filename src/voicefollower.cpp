#include "voicefollower.h"

#include <QAudioFormat>
#include <QAudioSource>
#include <QJsonDocument>
#include <QJsonObject>
#include <QMediaDevices>
#include <vosk_api.h>

namespace {
constexpr int SAMPLE_RATE_HZ = 16000;
constexpr int VOSK_LOG_LEVEL_QUIET = -1;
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

void VoiceFollower::start()
{
    if (m_source)
        return;
    if (!m_model) {
        vosk_set_log_level(VOSK_LOG_LEVEL_QUIET);
        m_model = vosk_model_new(m_modelPath.toUtf8().constData());
        if (!m_model) {
            Q_EMIT failed(QStringLiteral("Modello Vosk non trovato: ") + m_modelPath);
            return;
        }
    }
    const QAudioDevice device = QMediaDevices::defaultAudioInput();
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
    m_io = m_source->start(); // il dispositivo di sistema è condiviso (PipeWire): OBS può usarlo insieme
    connect(m_io, &QIODevice::readyRead, this, &VoiceFollower::onAudioReady);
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
}

void VoiceFollower::onAudioReady()
{
    if (!m_io || !m_recognizer)
        return;
    const QByteArray data = m_io->readAll();
    if (data.isEmpty())
        return;
    const bool sentenceEnded = vosk_recognizer_accept_waveform(m_recognizer, data.constData(), int(data.size())) != 0;
    const QByteArray json = QByteArray(sentenceEnded ? vosk_recognizer_result(m_recognizer) : vosk_recognizer_partial_result(m_recognizer));
    const QJsonObject object = QJsonDocument::fromJson(json).object();
    const QString text = object.value(sentenceEnded ? QStringLiteral("text") : QStringLiteral("partial")).toString();
    if (!text.isEmpty())
        Q_EMIT heard(text, sentenceEnded);
}
