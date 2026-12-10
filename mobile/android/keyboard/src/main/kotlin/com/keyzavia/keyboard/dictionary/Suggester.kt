package com.keyzavia.keyboard.dictionary

import com.keyzavia.keyboard.engine.KeyboardPage
import kotlin.math.abs
import kotlin.math.min

/**
 * Neighbouring letters on the layout: hitting a neighbour is the most common typo. Asked for every
 * letter compared by [Suggester], so kept in a flat table (layout letters are ASCII).
 */
class Proximity private constructor(neighbours: Map<Char, Set<Char>>) {
    private val table = BooleanArray(ASCII * ASCII).also { table ->
        for ((a, others) in neighbours) for (b in others) {
            if (a.code < ASCII && b.code < ASCII) table[a.code * ASCII + b.code] = true
        }
    }

    fun near(a: Char, b: Char): Boolean = a.code < ASCII && b.code < ASCII && table[a.code * ASCII + b.code]

    companion object {
        private const val ASCII = 128
        val NONE = Proximity(emptyMap())

        fun of(letters: KeyboardPage): Proximity {
            data class Center(val c: Char, val x: Float, val row: Int)
            val centers = letters.rows.flatMapIndexed { row, keys ->
                var x = (10 - keys.sumOf { it.width.toDouble() }.toFloat()) / 2
                keys.mapNotNull { key ->
                    val center = Center(key.label.firstOrNull() ?: ' ', x + key.width / 2, row)
                    x += key.width
                    center.takeIf { key.isLetter }
                }
            }
            return Proximity(
                centers.associate { a ->
                    a.c to centers.filter { b -> b.c != a.c && abs(b.row - a.row) <= 1 && abs(b.x - a.x) <= 1.01f }
                        .map { it.c }.toSet()
                },
            )
        }
    }
}

data class Suggestions(
    val typed: String,
    /** Best first; never contains [typed]. */
    val words: List<String>,
    /** What the word becomes when it ends (space, punctuation), or null to keep it. */
    val autocorrect: String?,
    val typedIsValid: Boolean,
) {
    companion object {
        val NONE = Suggestions("", emptyList(), null, false)
    }
}

/**
 * Local suggestions and corrections (INTAKE §6.1, §19: everything stays on the device).
 * Thread-safe: each call allocates its own buffers, so the service can run it on a worker
 * thread and, when a word ends before the worker answered, on the main thread.
 */
class Suggester(
    private val dictionary: Dictionary,
    private val learned: LearnedWords,
    private val proximity: Proximity,
) {
    private class Candidate(val word: String, val score: Int, val cost: Int, val correction: Boolean)

    fun suggest(typed: String): Suggestions {
        if (typed.isEmpty() || typed.length > MAX_LENGTH) return Suggestions.NONE
        val whole = lookup(typed)
        if (whole.typedIsValid || whole.autocorrect != null) return whole
        // « l'ecole » → « l' » + « école »
        val apostrophe = typed.indexOfLast { it == '\'' || it == '’' }
        if (apostrophe !in 1..typed.length - 3) return whole
        val prefix = typed.substring(0, apostrophe + 1)
        val rest = lookup(typed.substring(apostrophe + 1))
        return Suggestions(typed, rest.words.map { prefix + it }, rest.autocorrect?.let { prefix + it }, rest.typedIsValid)
    }

    private fun lookup(typed: String): Suggestions {
        val folded = WordFold.fold(typed)
        val candidates = HashMap<String, Candidate>()
        fun offer(candidate: Candidate) {
            val known = candidates[candidate.word]
            if (known == null || known.score < candidate.score) candidates[candidate.word] = candidate
        }

        var typedFrequency = if (learned.contains(typed)) MAX_FREQUENCY else -1
        for (i in dictionary.variants(folded)) {
            val word = dictionary.word(i)
            if (word == typed || (typed[0].isUpperCase() && word.equals(typed, ignoreCase = true))) {
                typedFrequency = maxOf(typedFrequency, dictionary.frequency(i))
            } else {
                offer(Candidate(word, dictionary.frequency(i) - VARIANT_PENALTY, 0, correction = true))
            }
        }

        val length = folded.length
        val maxCost = if (length <= 4) ONE_EDIT else 2 * ONE_EDIT
        val buffers = Array(3) { IntArray(MAX_LENGTH * 2 + 2) }
        var completions = 0
        for (i in 0 until dictionary.size) {
            val wordLength = dictionary.foldedLength(i)
            if (completions < MAX_COMPLETIONS && wordLength > length && startsWith(i, folded)) {
                // Within reach of a correction too: a last letter forgotten (« sall » → « salle »).
                val missing = (wordLength - length) * ONE_EDIT
                val reachable = length >= 2 && missing <= maxCost
                offer(Candidate(dictionary.word(i), dictionary.frequency(i) - COMPLETION_PENALTY, missing, correction = reachable))
                completions++
                continue
            }
            if (length < 2 || abs(wordLength - length) > maxCost / ONE_EDIT || !firstLetterFits(i, folded)) continue
            val cost = distance(folded, i, maxCost, buffers)
            if (cost in 1..maxCost) offer(Candidate(dictionary.word(i), dictionary.frequency(i) - cost * COST_WEIGHT, cost, correction = true))
        }
        learned.words.asSequence()
            .filter { val f = WordFold.fold(it); f.length > length && f.startsWith(folded) }
            .take(MAX_COMPLETIONS)
            .forEach { offer(Candidate(it, LEARNED_SCORE, 0, correction = false)) }

        val ranked = candidates.values.sortedByDescending { it.score }
        val corrections = ranked.filter { it.correction }
        val valid = typedFrequency >= 0
        val autocorrect = when {
            typed.drop(1).any { it.isUpperCase() } -> null // acronyms, brand names
            !valid -> corrections.firstOrNull()?.takeIf { isConfident(typed, it, corrections.getOrNull(1)) }?.word
            // A rare word whose accented form is far more common: « perche » → « perché », never « a » → « à ».
            else -> corrections.firstOrNull { it.cost == 0 }
                ?.takeIf { it.score + VARIANT_PENALTY - typedFrequency >= RARE_FORM_MARGIN }?.word
        }
        return Suggestions(
            typed = typed,
            words = ranked.asSequence().map { withCaseOf(typed, it.word) }.filter { it != typed }.distinct()
                .take(MAX_SUGGESTIONS).toList(),
            autocorrect = autocorrect?.let { withCaseOf(typed, it) },
            typedIsValid = valid,
        )
    }

    /** Autocorrect only when one candidate clearly wins (a wrong correction is worse than none). */
    private fun isConfident(typed: String, best: Candidate, second: Candidate?): Boolean {
        if (best.cost == 0) return true // only accents or case differ: ecole → école
        val margin = best.score - (second?.score ?: Int.MIN_VALUE / 2)
        return when {
            best.cost <= ONE_EDIT -> typed.length >= 3 && margin >= 12
            else -> typed.length >= 6 && margin >= 24
        }
    }

    private fun startsWith(i: Int, prefix: String): Boolean {
        val start = dictionary.foldStart[i]
        for (k in prefix.indices) if (dictionary.folded[start + k] != prefix[k]) return false
        return true
    }

    /** Typos rarely touch the first letter: it must match, be a neighbour, or be swapped with the second. */
    private fun firstLetterFits(i: Int, typed: String): Boolean {
        val start = dictionary.foldStart[i]
        val first = dictionary.folded[start]
        return first == typed[0] || proximity.near(first, typed[0]) ||
            (dictionary.foldedLength(i) > 1 && first == typed[1] && dictionary.folded[start + 1] == typed[0])
    }

    /**
     * Weighted Damerau-Levenshtein distance, abandoned as soon as it exceeds [maxCost]. Only the
     * band of cells within maxCost / ONE_EDIT of the diagonal can stay under [maxCost] (each step
     * off it costs ONE_EDIT): the others count as [FAR], which leaves every result up to [maxCost]
     * unchanged.
     */
    private fun distance(a: String, i: Int, maxCost: Int, rows: Array<IntArray>): Int {
        val b = dictionary.folded
        val bStart = dictionary.foldStart[i]
        val bLength = dictionary.foldedLength(i)
        if (bLength >= rows[0].size - 1) return Int.MAX_VALUE
        val band = maxCost / ONE_EDIT
        var before = rows[0]
        var previous = rows[1]
        var current = rows[2]
        for (y in 0..bLength) previous[y] = y * ONE_EDIT
        for (x in 1..a.length) {
            val first = maxOf(1, x - band)
            val last = minOf(bLength, x + band)
            current[first - 1] = if (first == 1) x * ONE_EDIT else FAR
            current[last + 1] = FAR // read as the cell above by the next row
            var rowMin = current[first - 1]
            val ac = a[x - 1]
            for (y in first..last) {
                val bc = b[bStart + y - 1]
                val substitution = when {
                    ac == bc -> 0
                    proximity.near(ac, bc) -> NEIGHBOUR
                    else -> ONE_EDIT
                }
                var cost = min(min(previous[y], current[y - 1]) + ONE_EDIT, previous[y - 1] + substitution)
                if (x > 1 && y > 1 && ac == b[bStart + y - 2] && a[x - 2] == bc) cost = min(cost, before[y - 2] + TRANSPOSITION)
                current[y] = cost
                rowMin = min(rowMin, cost)
            }
            if (rowMin > maxCost) return Int.MAX_VALUE
            val recycled = before
            before = previous
            previous = current
            current = recycled
        }
        return previous[bLength]
    }

    private fun withCaseOf(typed: String, word: String): String = when {
        typed.length > 1 && typed.all { !it.isLetter() || it.isUpperCase() } -> word.uppercase()
        typed[0].isUpperCase() -> word.replaceFirstChar { it.uppercaseChar() }
        else -> word
    }

    private companion object {
        const val MAX_LENGTH = 32
        const val MAX_SUGGESTIONS = 3
        const val MAX_COMPLETIONS = 3
        const val ONE_EDIT = 10
        const val NEIGHBOUR = 6
        const val TRANSPOSITION = 7
        const val COST_WEIGHT = 4
        const val VARIANT_PENALTY = 2
        const val COMPLETION_PENALTY = 15
        const val LEARNED_SCORE = 135
        const val MAX_FREQUENCY = 255
        const val RARE_FORM_MARGIN = 40
        const val FAR = Int.MAX_VALUE / 2
    }
}
