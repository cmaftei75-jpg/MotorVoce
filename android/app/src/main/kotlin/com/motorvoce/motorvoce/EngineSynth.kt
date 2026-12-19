package com.motorvoce.motorvoce

import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioTrack
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.sin

/**
 * Sintetizator de motor în timp real. Generează sunetul din turație și sarcină,
 * fără înregistrări: impulsuri de aprindere + armonici + filtru + saturație.
 * Merge în fundal și iese pe boxele mașinii prin Bluetooth.
 */
object EngineSynth {
    @Volatile var volume = 0.8f
    @Volatile private var targetRpm = 900f
    @Volatile private var targetLoad = 0f
    @Volatile private var running = false
    @Volatile private var p: Profile = Profile.of("v12")
    private var thread: Thread? = null

    class Profile(
        val cyl: Int, val harm: FloatArray, val cutoff: Float, val drive: Float,
        val burble: Float, val idle: Float, val res: Float, val noise: Float, val pulse: Float
    ) {
        companion object {
            fun of(id: String): Profile = when (id) {
                "v12" -> Profile(12, floatArrayOf(1f, .7f, .5f, .35f, .25f, .15f), 3600f, 2.0f, .04f, 850f, 4.0f, .03f, .45f)
                "v10" -> Profile(10, floatArrayOf(1f, .8f, .45f, .4f, .2f, .12f), 3200f, 2.6f, .06f, 900f, 3.5f, .04f, .55f)
                "v8" -> Profile(8, floatArrayOf(1f, .5f, .6f, .2f, .15f, .1f), 1500f, 3.2f, .38f, 750f, 2.2f, .05f, .8f)
                "v8f" -> Profile(8, floatArrayOf(1f, .75f, .4f, .3f, .2f, .1f), 2600f, 2.8f, .08f, 900f, 3.0f, .04f, .6f)
                "f6" -> Profile(6, floatArrayOf(1f, .6f, .5f, .4f, .2f, .1f), 2400f, 2.4f, .18f, 850f, 3.2f, .04f, .6f)
                "i6" -> Profile(6, floatArrayOf(1f, .4f, .35f, .3f, .15f, .1f), 2000f, 1.8f, .1f, 750f, 2.6f, .05f, .5f)
                "i4t" -> Profile(4, floatArrayOf(1f, .6f, .4f, .3f, .15f, .1f), 1800f, 2.2f, .15f, 800f, 2.8f, .09f, .6f)
                "rot" -> Profile(4, floatArrayOf(1f, .9f, .7f, .5f, .3f, .2f), 3800f, 2.0f, .02f, 1000f, 4.5f, .03f, .3f)
                "dsl" -> Profile(4, floatArrayOf(1f, .8f, .6f, .3f, .2f, .1f), 1200f, 3.0f, .25f, 750f, 5.0f, .12f, 1f)
                "ev" -> Profile(0, floatArrayOf(1f, .3f, .2f, 0f, 0f, 0f), 6000f, .8f, 0f, 0f, 0f, .01f, 0f)
                else -> of("v12")
            }
        }
    }

    fun setProfile(id: String) { p = Profile.of(id) }

    fun set(rpm: Float, load: Float) {
        targetRpm = rpm
        targetLoad = load.coerceIn(0f, 1f)
    }

    fun start() {
        running = true
        if (thread?.isAlive == true) return
        thread = Thread { loop() }.also {
            it.priority = Thread.MAX_PRIORITY
            it.start()
        }
    }

    fun stop() { running = false }

    private fun loop() {
        val sr = 44100
        val minBuf = AudioTrack.getMinBufferSize(sr, AudioFormat.CHANNEL_OUT_MONO, AudioFormat.ENCODING_PCM_16BIT)
        val track = AudioTrack.Builder()
            .setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_MEDIA)
                    .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                    .build()
            )
            .setAudioFormat(
                AudioFormat.Builder()
                    .setSampleRate(sr)
                    .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                    .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                    .build()
            )
            .setBufferSizeInBytes(max(minBuf, 4096))
            .setTransferMode(AudioTrack.MODE_STREAM)
            .build()
        track.play()

        val n = 256
        val out = ShortArray(n)
        val ph = FloatArray(6)
        val rnd = java.util.Random()
        var rpm = max(targetRpm, 600f)
        var load = 0f
        var gain = 0f
        var lp = 0f
        var lp2 = 0f
        var firePh = 0f
        var env = 0f
        var tFire = 0f
        var amPh = 0f
        var cylIdx = 0

        while (running || gain > 0.0005f) {
            val pr = p
            val tr = max(targetRpm, pr.idle)
            for (i in 0 until n) {
                rpm += (tr - rpm) * 0.0006f
                load += (targetLoad - load) * 0.0005f
                gain += ((if (running) volume else 0f) - gain) * 0.0004f

                val crank = rpm / 60f
                val fire = if (pr.cyl > 0) crank * pr.cyl / 2f else crank * 6f
                var s = 0f
                for (h in 0 until 6) {
                    val w = pr.harm[h]
                    if (w == 0f) continue
                    ph[h] += fire * (h + 1) / sr
                    if (ph[h] >= 1f) ph[h] -= 1f
                    s += w * (2f * ph[h] - 1f) * (if (h % 2 == 0) 1f else 0.6f)
                }
                s *= 0.22f

                if (pr.cyl > 0) {
                    firePh += fire / sr
                    if (firePh >= 1f) {
                        firePh -= 1f
                        tFire = 0f
                        cylIdx = (cylIdx + 1) % pr.cyl
                        val uneven = if (cylIdx % 2 == 0) 1f else 1f - pr.burble
                        env = (0.75f + 0.25f * rnd.nextFloat()) * uneven
                    }
                    tFire += 1f / sr
                    s += env * pr.pulse * sin(2.0 * PI * fire * pr.res * tFire).toFloat() * 0.6f
                    env *= 0.9990f - load * 0.0003f
                }

                s += (rnd.nextFloat() * 2f - 1f) * pr.noise * (0.3f + load)

                amPh += crank / 2f / sr
                if (amPh >= 1f) amPh -= 1f
                s *= 1f - pr.burble * (0.5f + 0.5f * sin(2.0 * PI * amPh).toFloat())

                val x = s * pr.drive * (0.6f + load)
                val sh = x / (1f + abs(x))
                val cut = pr.cutoff * (0.35f + load * 0.9f) + rpm * 0.4f
                val a = (2f * PI.toFloat() * cut / sr).coerceAtMost(0.95f)
                lp += a * (sh - lp)
                lp2 += a * (lp - lp2)
                val v = lp2 * gain * (0.6f + load * 0.4f) * 30000f
                out[i] = v.toInt().coerceIn(-32767, 32767).toShort()
            }
            track.write(out, 0, n)
        }
        try { track.stop() } catch (e: Exception) {}
        track.release()
    }
}
