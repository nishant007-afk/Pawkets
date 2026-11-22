package com.habitpet.habit_pet

import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioTrack
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors
import kotlin.math.PI
import kotlin.math.exp
import kotlin.math.sin

class MainActivity : FlutterActivity() {
    private val soundChannel = "com.habitpet.habit_pet/sound"
    private val soundExecutor = Executors.newSingleThreadExecutor()
    @Volatile private var activeTrack: AudioTrack? = null
    @Volatile private var latestPlayId: Long = 0L

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, soundChannel)
            .setMethodCallHandler { call, result ->
                if (call.method == "play") {
                    val type = call.argument<String>("type") ?: "tap"
                    val playId = ++latestPlayId
                    try {
                        activeTrack?.pause()
                        activeTrack?.flush()
                    } catch (_: Throwable) {}
                    soundExecutor.execute {
                        if (playId == latestPlayId) playCuteChime(type, playId)
                    }
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
    }

    private fun playCuteChime(type: String, playId: Long) {
        try {
            when (type) {
                "tap" -> playToneSequence(doubleArrayOf(587.33), intArrayOf(45), 0.14, playId)
                "complete" -> playToneSequence(doubleArrayOf(523.25, 659.25), intArrayOf(75, 120), 0.20, playId)
                "feed" -> playToneSequence(doubleArrayOf(392.00, 523.25), intArrayOf(80, 110), 0.18, playId)
                "pet" -> playToneSequence(doubleArrayOf(659.25, 783.99), intArrayOf(60, 90), 0.16, playId)
                "levelUp" -> playToneSequence(doubleArrayOf(523.25, 659.25, 783.99, 1046.50), intArrayOf(70, 70, 80, 170), 0.22, playId)
                "error" -> playToneSequence(doubleArrayOf(240.0, 196.0), intArrayOf(80, 120), 0.18, playId)
            }
        } catch (_: Throwable) {
            // Silently ignore audio hardware errors
        }
    }

    private fun playToneSequence(freqs: DoubleArray, durationsMs: IntArray, volume: Double, playId: Long) {
        val sampleRate = 22050
        var totalSamples = 0
        for (d in durationsMs) totalSamples += (sampleRate * d) / 1000
        val pcm = ShortArray(totalSamples)

        var offset = 0
        for (idx in freqs.indices) {
            val count = (sampleRate * durationsMs[idx]) / 1000
            val freq = freqs[idx]
            for (i in 0 until count) {
                val t = i.toDouble() / sampleRate
                val env = exp(-t * 14.0) * (1.0 - exp(-t * 180.0))
                val wave = sin(2.0 * PI * freq * t) * 0.78 + sin(4.0 * PI * freq * t) * 0.22
                val sample = (wave * env * volume * Short.MAX_VALUE).toInt()
                    .coerceIn(Short.MIN_VALUE.toInt(), Short.MAX_VALUE.toInt())
                pcm[offset + i] = sample.toShort()
            }
            offset += count
        }

        val track = AudioTrack.Builder()
            .setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
            )
            .setAudioFormat(
                AudioFormat.Builder()
                    .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                    .setSampleRate(sampleRate)
                    .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                    .build()
            )
            .setBufferSizeInBytes(pcm.size * 2)
            .setTransferMode(AudioTrack.MODE_STATIC)
            .build()

        if (playId != latestPlayId) {
            track.release()
            return
        }
        activeTrack = track
        track.write(pcm, 0, pcm.size)
        track.play()
        val totalMs = durationsMs.sum().toLong() + 40L
        val step = 15L
        var elapsed = 0L
        while (elapsed < totalMs && playId == latestPlayId) {
            Thread.sleep(step)
            elapsed += step
        }
        try {
            track.stop()
        } catch (_: Throwable) {}
        if (activeTrack === track) activeTrack = null
        track.release()
    }
}
