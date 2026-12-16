#include "apiserver.h"

#include <QDir>
#include <QFile>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QRandomGenerator>
#include <QStandardPaths>
#include <QTcpSocket>
#include <QTimer>

namespace {
constexpr quint16 DEFAULT_PORT = 8899;
constexpr qsizetype MAX_REQUEST_BYTES = 1024 * 1024 + 8192; // script fino a 1 MB più le intestazioni
constexpr qsizetype MAX_SCRIPT_CHARS = 1000000;
constexpr int REQUEST_TIMEOUT_MS = 5000;
constexpr int TOKEN_BYTES = 32;

QByteArray statusText(int code)
{
    switch (code) {
    case 200: return "OK";
    case 400: return "Bad Request";
    case 401: return "Unauthorized";
    case 403: return "Forbidden";
    case 404: return "Not Found";
    case 405: return "Method Not Allowed";
    case 413: return "Payload Too Large";
    default: return "Error";
    }
}

// Confronto a tempo costante per il token.
bool constantTimeEquals(const QByteArray &a, const QByteArray &b)
{
    if (a.size() != b.size())
        return false;
    unsigned char diff = 0;
    for (qsizetype i = 0; i < a.size(); ++i)
        diff |= static_cast<unsigned char>(a.at(i)) ^ static_cast<unsigned char>(b.at(i));
    return diff == 0;
}
} // namespace

ApiServer::ApiServer(QObject *parent)
    : QObject(parent)
{
    connect(&m_server, &QTcpServer::newConnection, this, &ApiServer::onNewConnection);
}

void ApiServer::loadOrCreateToken()
{
    const QString dir = QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation) + QStringLiteral("/qprompt");
    QDir().mkpath(dir);
    m_tokenPath = dir + QStringLiteral("/api-token");
    QFile file(m_tokenPath);
    if (file.open(QIODevice::ReadOnly)) {
        m_token = file.readAll().trimmed();
        file.close();
    }
    if (m_token.size() < TOKEN_BYTES * 2) {
        QByteArray raw;
        for (int i = 0; i < TOKEN_BYTES; ++i)
            raw.append(char(QRandomGenerator::system()->bounded(256)));
        m_token = raw.toHex();
        if (file.open(QIODevice::WriteOnly | QIODevice::Truncate)) {
            file.write(m_token + '\n');
            file.close();
        }
    }
    QFile::setPermissions(m_tokenPath, QFileDevice::ReadOwner | QFileDevice::WriteOwner);
}

bool ApiServer::start()
{
    if (qEnvironmentVariable("QPROMPT_API") == QLatin1String("0"))
        return false;
    loadOrCreateToken();
    bool ok = false;
    quint16 port = qEnvironmentVariable("QPROMPT_API_PORT", QString::number(DEFAULT_PORT)).toUShort(&ok);
    if (!ok || port == 0)
        port = DEFAULT_PORT;
    // Solo loopback: mai raggiungibile da altre macchine.
    if (!m_server.listen(QHostAddress::LocalHost, port)) {
        qWarning() << "API QPrompt: porta" << port << "non disponibile:" << m_server.errorString();
        return false;
    }
    m_port = m_server.serverPort();
    return true;
}

void ApiServer::setStatus(const QVariantMap &status)
{
    m_status = status;
}

void ApiServer::onNewConnection()
{
    while (QTcpSocket *socket = m_server.nextPendingConnection()) {
        m_buffers.insert(socket, QByteArray());
        connect(socket, &QTcpSocket::readyRead, this, [this, socket]() { onReadyRead(socket); });
        connect(socket, &QTcpSocket::disconnected, this, [this, socket]() {
            m_buffers.remove(socket);
            socket->deleteLater();
        });
        // Richieste che non finiscono mai vengono chiuse.
        QTimer::singleShot(REQUEST_TIMEOUT_MS, socket, [socket]() {
            if (socket->state() != QAbstractSocket::UnconnectedState)
                socket->disconnectFromHost();
        });
    }
}

void ApiServer::onReadyRead(QTcpSocket *socket)
{
    QByteArray &buffer = m_buffers[socket];
    buffer.append(socket->readAll());
    if (buffer.size() > MAX_REQUEST_BYTES) {
        respond(socket, 413, QJsonObject{{QStringLiteral("error"), QStringLiteral("richiesta troppo grande")}});
        return;
    }
    const qsizetype headerEnd = buffer.indexOf("\r\n\r\n");
    if (headerEnd < 0)
        return;
    const QList<QByteArray> lines = buffer.left(headerEnd).split('\n');
    const QList<QByteArray> requestLine = lines.value(0).trimmed().split(' ');
    if (requestLine.size() < 2) {
        respond(socket, 400, QJsonObject{{QStringLiteral("error"), QStringLiteral("richiesta non valida")}});
        return;
    }
    QHash<QByteArray, QByteArray> headers;
    for (qsizetype i = 1; i < lines.size(); ++i) {
        const qsizetype colon = lines.at(i).indexOf(':');
        if (colon > 0)
            headers.insert(lines.at(i).left(colon).trimmed().toLower(), lines.at(i).mid(colon + 1).trimmed());
    }
    const qsizetype length = headers.value("content-length", "0").toLongLong();
    if (length < 0 || length > MAX_REQUEST_BYTES) {
        respond(socket, 413, QJsonObject{{QStringLiteral("error"), QStringLiteral("richiesta troppo grande")}});
        return;
    }
    const qsizetype bodyStart = headerEnd + 4;
    if (buffer.size() - bodyStart < length)
        return; // il corpo non è ancora completo
    const QByteArray body = buffer.mid(bodyStart, length);
    // Il percorso senza query string.
    QByteArray path = requestLine.at(1);
    const qsizetype query = path.indexOf('?');
    if (query >= 0)
        path.truncate(query);
    handle(socket, requestLine.at(0).toUpper(), path, headers, body);
}

bool ApiServer::authorized(const QHash<QByteArray, QByteArray> &headers) const
{
    QByteArray supplied = headers.value("x-qprompt-token");
    if (supplied.isEmpty()) {
        const QByteArray auth = headers.value("authorization");
        if (auth.startsWith("Bearer "))
            supplied = auth.mid(7).trimmed();
    }
    return !m_token.isEmpty() && constantTimeEquals(supplied, m_token);
}

void ApiServer::respond(QTcpSocket *socket, int code, const QJsonObject &body)
{
    const QByteArray payload = QJsonDocument(body).toJson(QJsonDocument::Compact);
    QByteArray response = "HTTP/1.1 " + QByteArray::number(code) + ' ' + statusText(code) + "\r\n";
    response += "Content-Type: application/json; charset=utf-8\r\n";
    response += "Content-Length: " + QByteArray::number(payload.size()) + "\r\n";
    response += "Cache-Control: no-store\r\nConnection: close\r\n\r\n";
    socket->write(response + payload);
    socket->disconnectFromHost();
}

void ApiServer::handle(QTcpSocket *socket, const QByteArray &method, const QByteArray &path, const QHash<QByteArray, QByteArray> &headers, const QByteArray &body)
{
    // Un browser manda sempre Origin o Sec-Fetch-Site: le richieste da pagine web non passano.
    if (headers.contains("origin") || headers.contains("sec-fetch-site")) {
        respond(socket, 403, QJsonObject{{QStringLiteral("error"), QStringLiteral("richieste da browser non ammesse")}});
        return;
    }
    if (!authorized(headers)) {
        respond(socket, 401, QJsonObject{{QStringLiteral("error"), QStringLiteral("token mancante o errato")}});
        return;
    }
    if (method == "GET" && path == "/status") {
        respond(socket, 200, QJsonObject::fromVariantMap(m_status));
        return;
    }
    if (method != "POST") {
        respond(socket, path == "/status" ? 405 : 404, QJsonObject{{QStringLiteral("error"), QStringLiteral("percorso o metodo non valido")}});
        return;
    }
    QJsonObject json;
    if (!body.trimmed().isEmpty()) {
        QJsonParseError parseError;
        const QJsonDocument doc = QJsonDocument::fromJson(body, &parseError);
        if (parseError.error != QJsonParseError::NoError || !doc.isObject()) {
            respond(socket, 400, QJsonObject{{QStringLiteral("error"), QStringLiteral("il corpo deve essere un oggetto JSON")}});
            return;
        }
        json = doc.object();
    }
    QString name;
    QVariantMap args;
    if (path == "/script") {
        if (!json.value(QStringLiteral("text")).isString() || json.value(QStringLiteral("text")).toString().size() > MAX_SCRIPT_CHARS) {
            respond(socket, 400, QJsonObject{{QStringLiteral("error"), QStringLiteral("serve \"text\" (stringa, massimo 1.000.000 caratteri)")}});
            return;
        }
        name = QStringLiteral("script");
        args.insert(QStringLiteral("text"), json.value(QStringLiteral("text")).toString());
        args.insert(QStringLiteral("append"), json.value(QStringLiteral("append")).toBool(false));
        args.insert(QStringLiteral("format"), json.value(QStringLiteral("format")).toBool(false));
    } else if (path == "/start" || path == "/stop" || path == "/restart") {
        name = QString::fromLatin1(path.mid(1));
    } else if (path == "/voice") {
        if (!json.value(QStringLiteral("enabled")).isBool()) {
            respond(socket, 400, QJsonObject{{QStringLiteral("error"), QStringLiteral("serve \"enabled\" (true/false)")}});
            return;
        }
        name = QStringLiteral("voice");
        args.insert(QStringLiteral("enabled"), json.value(QStringLiteral("enabled")).toBool());
    } else if (path == "/settings") {
        name = QStringLiteral("settings");
        for (const QString &key : {QStringLiteral("velocity"), QStringLiteral("fontSize"), QStringLiteral("opacity")}) {
            if (json.contains(key)) {
                if (!json.value(key).isDouble()) {
                    respond(socket, 400, QJsonObject{{QStringLiteral("error"), key + QStringLiteral(" deve essere un numero")}});
                    return;
                }
                args.insert(key, json.value(key).toDouble());
            }
        }
    } else {
        respond(socket, 404, QJsonObject{{QStringLiteral("error"), QStringLiteral("percorso sconosciuto")}});
        return;
    }
    Q_EMIT command(name, args);
    respond(socket, 200, QJsonObject{{QStringLiteral("ok"), true}, {QStringLiteral("command"), name}});
}
