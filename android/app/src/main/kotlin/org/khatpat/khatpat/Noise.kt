package org.khatpat.khatpat

import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioTrack
import kotlin.concurrent.thread
import kotlin.random.Random

private const val RATE = 44100

/** White, pink and brown noise and a kind of rain, made as it plays. */
class Noise {
    private class Player(val kind: String) {
        @Volatile var playing = true
    }

    private var current: Player? = null

    fun stop() {
        current?.playing = false
        current = null
    }

    fun play(kind: String?) {
        stop()
        if (kind == null) return
        val player = Player(kind)
        current = player
        thread(name = "noise") { run(player) }
    }

    private fun run(player: Player) {
        val format = AudioFormat.Builder()
            .setSampleRate(RATE)
            .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
            .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
            .build()
        val smallest = AudioTrack.getMinBufferSize(
            RATE, AudioFormat.CHANNEL_OUT_MONO, AudioFormat.ENCODING_PCM_16BIT,
        )
        val track = AudioTrack.Builder()
            .setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_MEDIA)
                    .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                    .build(),
            )
            .setAudioFormat(format)
            .setBufferSizeInBytes(maxOf(smallest, 16384))
            .build()
        val buffer = ShortArray(2048)
        val random = Random.Default
        var b0 = 0.0
        var b1 = 0.0
        var b2 = 0.0
        var brown = 0.0
        var hiss = 0.0
        var drop = 0.0
        var faded = 0
        try {
            track.play()
            while (player.playing) {
                for (i in buffer.indices) {
                    val white = random.nextDouble() * 2 - 1
                    val sample = when (player.kind) {
                        "pink" -> {
                            // Paul Kellet's three-pole approximation.
                            b0 = 0.99765 * b0 + white * 0.0990460
                            b1 = 0.96300 * b1 + white * 0.2965164
                            b2 = 0.57000 * b2 + white * 1.0526913
                            (b0 + b1 + b2 + white * 0.1848) * 0.08
                        }
                        "brown" -> {
                            brown = (brown + white * 0.02) / 1.02
                            brown * 2.5
                        }
                        "rain" -> {
                            // A soft hiss with single drops dying away on top.
                            hiss += 0.35 * (white - hiss)
                            if (random.nextInt(900) == 0) drop = random.nextDouble() * 0.6
                            drop *= 0.992
                            hiss * 0.25 + white * drop * 0.5
                        }
                        else -> white * 0.2
                    }
                    // Half a second of fading in avoids a click.
                    if (faded < RATE / 2) faded++
                    val level = sample.coerceIn(-1.0, 1.0) * faded / (RATE / 2)
                    buffer[i] = (level * Short.MAX_VALUE).toInt().toShort()
                }
                if (track.write(buffer, 0, buffer.size) < 0) break
            }
        } finally {
            track.release()
        }
    }
}
