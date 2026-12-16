#pragma once
// Confronta le parole sentite dal microfono con quelle dello script e dice a che punto è la lettura.
// Solo logica, nessuna dipendenza da Vosk o dall'audio: si prova da sola.
#include <QList>
#include <QRegularExpression>
#include <QString>
#include <QStringList>

namespace VoiceMatch {

constexpr int LOOKBACK_WORDS = 60;  // quante parole indietro cerco se rileggi una frase precedente
constexpr int LOOKAHEAD_WORDS = 40; // quante parole avanti cerco se salti un pezzo
constexpr int MAX_TAIL_WORDS = 4;   // quante delle ultime parole sentite uso per cercare
constexpr int NEAR_FORWARD_WORDS = 3;   // entro questa distanza avanti basta una parola
constexpr int MID_FORWARD_WORDS = 12;   // entro questa distanza avanti bastano due parole
constexpr int MID_BACKWARD_WORDS = 8;   // idem all'indietro
constexpr int FAR_BACKWARD_WORDS = 25;  // rilettura di una frase precedente: bastano 3 parole di fila, con conferma
constexpr int PENDING_TOLERANCE_WORDS = 2;
constexpr int TAIL_SCORE_WORDS = 6; // quante delle ultime parole sentite entrano nel punteggio
constexpr int MAX_SCRIPT_GAP = 2;   // parole dello script che posso saltare tra due parole sentite (parlo veloce, Vosk ne perde)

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
        m_pending = -1;
        m_lastHeard.clear();
    }
    int nextIndex() const { return m_next; }
    // Sposta la posizione attesa (usato a fine riga).
    void jumpTo(int index)
    {
        m_next = qBound(0, index, int(m_words.size()));
        m_pending = -1;
    }

    // Parole minime da riconoscere di fila per accettare uno spostamento di `delta` parole (positivo = avanti).
    static int wordsNeeded(int delta)
    {
        if (delta >= 0 && delta <= NEAR_FORWARD_WORDS)
            return 1;
        if ((delta > NEAR_FORWARD_WORDS && delta <= MID_FORWARD_WORDS) || (delta < 0 && delta >= -MID_BACKWARD_WORDS))
            return 2;
        if (delta < -MID_BACKWARD_WORDS && delta >= -FAR_BACKWARD_WORDS)
            return 3;
        return MAX_TAIL_WORDS; // salti lontani: servono 4 parole di fila
    }

    // Aggiorna con le parole appena sentite. Ritorna l'indice dell'ultima parola riconosciuta se la posizione è cambiata, altrimenti -1.
    // Si muove sia avanti sia indietro (se rileggi una frase). I salti lontani vanno confermati da due aggiornamenti.
    int update(const QStringList &heard, bool isFinal = false)
    {
        if (heard.isEmpty() || m_words.isEmpty())
            return -1;
        // Vosk ripete lo stesso testo parziale più volte: una ripetizione non è una conferma.
        const QString joined = heard.join(QLatin1Char(' '));
        if (joined == m_lastHeard && !isFinal)
            return -1;
        m_lastHeard = joined;
        const int total = int(m_words.size());
        const int from = qMax(0, m_next - LOOKBACK_WORDS);
        const int to = qMin(total, m_next + LOOKAHEAD_WORDS);
        {
            int best = -1;
            int bestScore = 0;
            int bestDistance = INT_MAX;
            // Se l'ultima parola sentita è sbagliata provo anche senza di essa.
            for (int drop = 0; drop <= 1; ++drop) {
                for (int j = from; j < to; ++j) {
                    const int score = matchScore(heard, drop, j);
                    if (score == 0 || score < wordsNeeded(j + 1 - m_next))
                        continue;
                    const int distance = qAbs(j + 1 - m_next);
                    if (score > bestScore || (score == bestScore && distance < bestDistance)) {
                        best = j;
                        bestScore = score;
                        bestDistance = distance;
                    }
                }
                if (best >= 0)
                    break;
            }
            if (best < 0)
                return -1;
            if (best + 1 == m_next)
                return -1; // già qui
            const int delta = best + 1 - m_next;
            const bool far = delta > MID_FORWARD_WORDS || delta < -MID_BACKWARD_WORDS;
            // Conferma = stesso punto visto con un testo diverso, oppure col risultato definitivo di Vosk.
            const bool confirmed = m_pending >= 0 && qAbs(best - m_pending) <= PENDING_TOLERANCE_WORDS && (isFinal || joined != m_pendingHeard);
            if (far && !confirmed) {
                if (m_pending < 0 || qAbs(best - m_pending) > PENDING_TOLERANCE_WORDS) {
                    m_pending = best; // primo avvistamento: aspetto la conferma
                    m_pendingHeard = joined;
                }
                return -1;
            }
            m_pending = -1;
            m_next = best + 1;
            return best;
        }
        return -1;
    }

    // Quante parole sentite (fino a TAIL_SCORE_WORDS) ritrovo, in ordine, nello script che finisce in j.
    // Tollera parole sentite in più e parole dello script saltate. La parola finale deve coincidere.
    int matchScore(const QStringList &heard, int drop, int j) const
    {
        const int last = int(heard.size()) - 1 - drop;
        if (last < 0 || m_words.at(j) != heard.at(last))
            return 0;
        int score = 1;
        int p = j - 1;
        for (int t = last - 1; t >= 0 && t > last - TAIL_SCORE_WORDS; --t) {
            for (int q = p; q >= 0 && q >= p - MAX_SCRIPT_GAP; --q) {
                if (m_words.at(q) == heard.at(t)) {
                    ++score;
                    p = q - 1;
                    break;
                }
            }
        }
        return score;
    }

private:
    QStringList m_words;
    int m_next = 0;
    int m_pending = -1;
    QString m_lastHeard;
    QString m_pendingHeard;
};

} // namespace VoiceMatch
