#pragma once
// Confronta le parole sentite dal microfono con quelle dello script e dice a che punto è la lettura.
// Solo logica, nessuna dipendenza da Vosk o dall'audio: si prova da sola.
#include <QList>
#include <QRegularExpression>
#include <QString>
#include <QStringList>

namespace VoiceMatch {

constexpr int LOOKBACK_WORDS = 2;   // tolleranza per parole ripetute o riascoltate
constexpr int LOOKAHEAD_WORDS = 25; // quante parole avanti cerco se salti un pezzo
constexpr int MAX_TAIL_WORDS = 3;   // quante delle ultime parole sentite uso per cercare

// Parole = sequenze di lettere e cifre; apostrofi e punteggiatura separano, uguale per script e voce.
inline QStringList tokens(const QString &text)
{
    static const QRegularExpression word(QStringLiteral("[\\p{L}\\p{N}]+"));
    QStringList out;
    auto it = word.globalMatch(text.toLower());
    while (it.hasNext())
        out << it.next().captured();
    return out;
}

class Matcher
{
public:
    void setWords(const QStringList &words, int startIndex = 0)
    {
        m_words = words;
        m_next = qBound(0, startIndex, int(words.size()));
    }
    int nextIndex() const { return m_next; }

    // Aggiorna con le parole appena sentite. Ritorna l'indice dell'ultima parola riconosciuta, oppure -1.
    int update(const QStringList &heard)
    {
        if (heard.isEmpty() || m_words.isEmpty())
            return -1;
        const int tailMax = qMin(int(heard.size()), MAX_TAIL_WORDS);
        const int from = qMax(0, m_next - LOOKBACK_WORDS);
        const int to = qMin(int(m_words.size()), m_next + LOOKAHEAD_WORDS);
        for (int k = tailMax; k >= 1; --k) {
            // Una sola parola sentita basta solo se è vicina; sequenze più lunghe valgono anche più lontano.
            const int reach = (k == 1) ? qMin(to, m_next + 4) : to;
            int best = -1;
            int bestDistance = INT_MAX;
            for (int j = from + k - 1; j < reach; ++j) {
                bool ok = true;
                for (int t = 0; t < k && ok; ++t)
                    ok = m_words.at(j - t) == heard.at(heard.size() - 1 - t);
                if (!ok)
                    continue;
                const int distance = qAbs(j + 1 - m_next);
                if (distance < bestDistance) {
                    best = j;
                    bestDistance = distance;
                }
            }
            if (best >= 0 && best + 1 > m_next) { // solo in avanti
                m_next = best + 1;
                return best;
            }
            if (best >= 0)
                return -1; // già riconosciuto: nessun movimento
        }
        return -1;
    }

private:
    QStringList m_words;
    int m_next = 0;
};

} // namespace VoiceMatch
