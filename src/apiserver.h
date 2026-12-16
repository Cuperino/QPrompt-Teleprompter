#pragma once
// API HTTP locale per controllare QPrompt da altri programmi (per esempio Claude tramite un server MCP).
// Ascolta solo su 127.0.0.1, richiede un token (file in ~/.config/qprompt/api-token) e rifiuta le richieste
// che arrivano da un browser (Origin / Sec-Fetch-Site), così una pagina web non può comandare l'app.
#include <QHash>
#include <QObject>
#include <QTcpServer>
#include <QVariantMap>

class QTcpSocket;

class ApiServer : public QObject
{
    Q_OBJECT
public:
    explicit ApiServer(QObject *parent = nullptr);

    // Avvia il server. Ritorna false se disattivato (QPROMPT_API=0) o se la porta è occupata.
    bool start();
    quint16 port() const { return m_port; }
    QString tokenPath() const { return m_tokenPath; }

    // Lo stato mostrato da GET /status; lo aggiorna QML periodicamente.
    Q_INVOKABLE void setStatus(const QVariantMap &status);

Q_SIGNALS:
    // Un comando valido: script, start, stop, restart, voice, settings.
    void command(const QString &name, const QVariantMap &args);

private Q_SLOTS:
    void onNewConnection();

private:
    void onReadyRead(QTcpSocket *socket);
    void respond(QTcpSocket *socket, int code, const QJsonObject &body);
    void handle(QTcpSocket *socket, const QByteArray &method, const QByteArray &path, const QHash<QByteArray, QByteArray> &headers, const QByteArray &body);
    bool authorized(const QHash<QByteArray, QByteArray> &headers) const;
    void loadOrCreateToken();

    QTcpServer m_server;
    QHash<QTcpSocket *, QByteArray> m_buffers;
    QVariantMap m_status;
    QByteArray m_token;
    QString m_tokenPath;
    quint16 m_port = 0;
};
