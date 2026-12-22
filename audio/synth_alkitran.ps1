$ErrorActionPreference = "Stop"

$outDir = "C:\Users\qflakee\.gemini\antigravity\scratch\BackstageCouture_Audio"
if (!(Test-Path $outDir)) { New-Item -ItemType Directory -Path $outDir -Force | Out-Null }
$outWav = Join-Path $outDir "Backstage_Alkitran_132BPM_Loop.wav"

$code = @'
using System;
using System.IO;

public static class BerlinTechnoSynth
{
    private const int SR = 44100;
    private const double BPM = 132.0;
    private const int BARS = 32;
    private const int WARM_BARS = 2;

    private static double Clamp(double x, double lo, double hi)
    {
        if (x < lo) return lo;
        if (x > hi) return hi;
        return x;
    }

    private static double FastTanh(double x)
    {
        if (x > 4.0) return 1.0;
        if (x < -4.0) return -1.0;
        double e2 = Math.Exp(2.0 * x);
        return (e2 - 1.0) / (e2 + 1.0);
    }

    private static double WrapPhase(double p)
    {
        p = p - Math.Floor(p);
        return p;
    }

    // 2-pole State Variable Filter (Low-Pass / Band-Pass / High-Pass)
    private sealed class SVF
    {
        private double low = 0.0;
        private double band = 0.0;
        public void Process(double input, double cutoffHz, double q, out double lp, out double bp, out double hp)
        {
            double fc = Clamp(cutoffHz, 25.0, SR * 0.42);
            double f = 2.0 * Math.Sin(Math.PI * fc / SR);
            double damp = Clamp(1.0 / q, 0.12, 2.0);
            hp = input - low - damp * band;
            band += f * hp;
            low += f * band;
            // Soft stabilizer to prevent runaway at high resonance
            band = Clamp(band, -8.0, 8.0);
            low = Clamp(low, -8.0, 8.0);
            lp = low;
            bp = band;
        }
    }

    private sealed class DelayLine
    {
        private readonly double[] buf;
        private int idx = 0;
        public DelayLine(int len) { buf = new double[Math.Max(1, len)]; }
        public double Read() { return buf[idx]; }
        public void Write(double x)
        {
            buf[idx] = x;
            idx++;
            if (idx >= buf.Length) idx = 0;
        }
    }

    private sealed class CombFilter
    {
        private readonly double[] buf;
        private int idx = 0;
        private double lpState = 0.0;
        private readonly double fb;
        private readonly double damp;
        public CombFilter(int len, double feedback, double damping)
        {
            buf = new double[Math.Max(1, len)];
            fb = feedback;
            damp = damping;
        }
        public double Process(double input)
        {
            double y = buf[idx];
            lpState = y * (1.0 - damp) + lpState * damp;
            buf[idx] = input + lpState * fb;
            idx++;
            if (idx >= buf.Length) idx = 0;
            return y;
        }
    }

    private sealed class AllpassFilter
    {
        private readonly double[] buf;
        private int idx = 0;
        private readonly double g;
        public AllpassFilter(int len, double gain)
        {
            buf = new double[Math.Max(1, len)];
            g = gain;
        }
        public double Process(double input)
        {
            double b = buf[idx];
            double y = -input + b;
            buf[idx] = input + b * g;
            idx++;
            if (idx >= buf.Length) idx = 0;
            return y;
        }
    }

    public static string Render(string path)
    {
        double secPerBeat = 60.0 / BPM;
        double secPerStep = secPerBeat * 0.25; // 16th note
        int samplesPerBeat = (int)Math.Round(secPerBeat * SR);
        int samplesPerStep = (int)Math.Round(secPerStep * SR);
        int samplesPerBar = samplesPerStep * 16;

        int totalBars = BARS + WARM_BARS;
        int outSamples = BARS * samplesPerBar;
        double[] outL = new double[outSamples];
        double[] outR = new double[outSamples];

        // Deterministic PRNG for crisp reproducible noise & groove
        Random rng = new Random(132199);

        // Hypnotic dark minor sequence (F#1, G1, A1, C#2 Phrygian/minor warehouse motif)
        double[] seqNotes = new double[] {
            46.25, 46.25, 49.00, 46.25,  46.25, 55.00, 49.00, 46.25,
            46.25, 46.25, 69.30, 46.25,  49.00, 46.25, 55.00, 49.00
        };
        double[] seqAccent = new double[] {
            1.00, 0.35, 0.85, 0.40,  0.90, 0.65, 0.45, 0.30,
            1.00, 0.40, 0.95, 0.35,  0.80, 0.50, 0.70, 0.38
        };

        // Oscillators
        double kickPhase = 0.0;
        double synthPh1 = 0.0, synthPh2 = 0.0, fmModPh = 0.0, subPh = 0.0;
        double clangPh1 = 0.0, clangPh2 = 0.0, clangPh3 = 0.0;
        double[] hatPh = new double[6];
        double[] hatFreqs = new double[] { 205.3, 304.4, 369.6, 522.7, 540.0, 800.0 };

        // Filters
        SVF synthSvfL = new SVF();
        SVF synthSvfR = new SVF();
        SVF rumbleSvf = new SVF();
        SVF hatSvf = new SVF();
        SVF riserSvf = new SVF();
        SVF clangSvf = new SVF();

        // Dotted-eighth (3/16) stereo ping-pong delay
        int delayLenL = (int)(secPerStep * 3.0 * SR);
        int delayLenR = (int)(secPerStep * 6.0 * SR * 0.5 + 170);
        DelayLine dlyL = new DelayLine(delayLenL);
        DelayLine dlyR = new DelayLine(delayLenR);

        // Rumble multi-tap warehouse delays
        DelayLine rmb1 = new DelayLine((int)(secPerStep * 1.5 * SR));
        DelayLine rmb2 = new DelayLine((int)(secPerStep * 2.5 * SR));
        DelayLine rmb3 = new DelayLine((int)(secPerStep * 3.0 * SR));

        // Stereo cavernous warehouse reverb (4 parallel combs + 2 allpasses per side)
        CombFilter[] combsL = new CombFilter[] {
            new CombFilter(1687, 0.80, 0.40),
            new CombFilter(2053, 0.79, 0.44),
            new CombFilter(2477, 0.77, 0.46),
            new CombFilter(2897, 0.76, 0.50)
        };
        CombFilter[] combsR = new CombFilter[] {
            new CombFilter(1759, 0.80, 0.41),
            new CombFilter(2131, 0.79, 0.43),
            new CombFilter(2551, 0.77, 0.47),
            new CombFilter(2969, 0.76, 0.51)
        };
        AllpassFilter apL1 = new AllpassFilter(225, 0.5);
        AllpassFilter apL2 = new AllpassFilter(556, 0.5);
        AllpassFilter apR1 = new AllpassFilter(241, 0.5);
        AllpassFilter apR2 = new AllpassFilter(577, 0.5);

        // DC blocker states
        double dcInL = 0.0, dcOutL = 0.0, dcInR = 0.0, dcOutR = 0.0;

        // Trigger times (in samples since last trigger)
        int kickAge = 999999;
        int synthAge = 999999;
        int hatAge = 999999;
        int clangAge = 999999;
        double hatDecay = 0.032;
        double hatVel = 0.0;
        double curNote = 46.25;
        double curAccent = 1.0;
        double clangVel = 0.0;
        double lastRumbleTap = 0.0;

        // Envelope trackers
        double globalTick = 0.0;
        int totalSamples = totalBars * samplesPerBar;
        int warmSamples = WARM_BARS * samplesPerBar;

        for (int n = 0; n < totalSamples; n++)
        {
            int barIdxAbs = n / samplesPerBar;
            int effBar = (n < warmSamples) ? (BARS - WARM_BARS + barIdxAbs) : (barIdxAbs - WARM_BARS); // 0..31
            int sampleInBar = n % samplesPerBar;
            int stepInBar = sampleInBar / samplesPerStep; // 0..15
            int sampleInStep = sampleInBar % samplesPerStep;
            int sampleInBeat = n % samplesPerBeat;
            double beatPos = (double)sampleInBeat / samplesPerBeat;

            // Arrangement curves (0..1)
            bool hasKick = true;
            bool hasRumble = (effBar >= 0);
            bool hasOffHat = (effBar >= 4);
            bool hasTicks = (effBar >= 8);
            bool hasClang = (effBar >= 8 && effBar < 28);
            bool isPeak = (effBar >= 16 && effBar < 24);
            bool isBreak = (effBar == 15); // brief dramatic kick drop before peak!
            bool isOutro = (effBar >= 28);

            // Slight dramatic drop at bar 15 last beat
            if (isBreak && stepInBar >= 12) hasKick = false;

            // --- Triggers on step boundary ---
            if (sampleInStep == 0)
            {
                if (hasKick && (stepInBar % 4 == 0))
                {
                    kickAge = 0;
                    kickPhase = 0.0;
                }

                // Polyrhythmic 16th-note hypnotic synth accent pattern (3/16 & 5/16 feel)
                int polyIdx = (effBar * 16 + stepInBar) % 16;
                curNote = seqNotes[polyIdx];
                // Subtle octave jump on peak bars for hypnotic tension
                if (isPeak && (stepInBar == 10 || stepInBar == 14)) curNote *= 2.0;
                curAccent = seqAccent[polyIdx];
                synthAge = 0;

                // Hi-hats
                if (hasOffHat && (stepInBar % 4 == 2))
                {
                    hatAge = 0;
                    hatDecay = isPeak ? 0.145 : 0.115;
                    hatVel = isPeak ? 0.92 : 0.72;
                }
                else if (hasTicks && (stepInBar % 2 == 1 || stepInBar == 14))
                {
                    hatAge = 0;
                    hatDecay = 0.026;
                    hatVel = (stepInBar == 14) ? 0.48 : 0.34;
                }
                else if (hasTicks && stepInBar == 4)
                {
                    hatAge = 0;
                    hatDecay = 0.022;
                    hatVel = 0.25;
                }

                // Industrial warehouse metallic clang (syncopated polyrhythm)
                if (hasClang && (stepInBar == 3 || stepInBar == 6 || stepInBar == 11 || (isPeak && stepInBar == 15)))
                {
                    clangAge = 0;
                    clangVel = isPeak ? 0.85 : 0.60;
                    clangPh1 = 0.0; clangPh2 = 0.0; clangPh3 = 0.0;
                }
            }

            double tKick = (double)kickAge / SR;
            double tSynth = (double)synthAge / SR;
            double tHat = (double)hatAge / SR;
            double tClang = (double)clangAge / SR;

            // --- 1. TR-909 Punch Kick ---
            double kick = 0.0;
            if (tKick < 0.42)
            {
                double pitchEnv = Math.Exp(-tKick / 0.030);
                double fKick = 46.25 + 128.0 * pitchEnv; // tuned to F#1!
                kickPhase += fKick / SR;
                double body = Math.Sin(2.0 * Math.PI * kickPhase) * Math.Exp(-tKick / 0.22);
                double click = (rng.NextDouble() * 2.0 - 1.0) * Math.Exp(-tKick / 0.0045) * 0.45
                             + Math.Sin(2.0 * Math.PI * 1900.0 * tKick) * Math.Exp(-tKick / 0.003) * 0.30;
                double amp = Math.Min(1.0, tKick / 0.0012);
                kick = FastTanh((body * 1.45 + click) * 1.35) * amp * 0.72;
            }

            // --- 2. Tresor / Berghain Sidechained Sub Rumble ---
            double rumble = 0.0;
            if (hasRumble)
            {
                double rSrc = kick * 0.75 + lastRumbleTap * 0.42;
                double d1 = rmb1.Read();
                double d2 = rmb2.Read();
                double d3 = rmb3.Read();
                double rMix = d1 * 0.48 + d2 * 0.36 + d3 * 0.28;
                rmb1.Write(rSrc + d2 * 0.24);
                rmb2.Write(d1 * 0.45 + rSrc * 0.35);
                rmb3.Write(d2 * 0.40 + rSrc * 0.25);
                double rLp, rBp, rHp;
                rumbleSvf.Process(rMix, 108.0, 0.85, out rLp, out rBp, out rHp);
                lastRumbleTap = rLp;
                // Sidechain duck right on beat downbeat so kick hits razor-tight
                double sc = Clamp((beatPos - 0.14) / 0.32, 0.0, 1.0);
                sc = sc * sc;
                double rLevel = isPeak ? 0.56 : (isOutro ? 0.36 : 0.46);
                rumble = FastTanh(rLp * 2.1) * sc * rLevel;
            }

            // --- 3. Hypnotic Modular Dark Synth (FM + Detuned Saw + SVF + Ping-Pong Delay) ---
            double synthEnv = Math.Exp(-tSynth / (0.068 + 0.085 * curAccent));
            double synAtk = Math.Min(1.0, tSynth / 0.003);
            double fmAmt = (isPeak ? 2.6 : 1.7) * Math.Exp(-tSynth / 0.055);
            fmModPh = WrapPhase(fmModPh + (curNote * 2.01) / SR);
            double fmMod = Math.Sin(2.0 * Math.PI * fmModPh) * fmAmt;

            synthPh1 = WrapPhase(synthPh1 + (curNote * 0.996) / SR);
            synthPh2 = WrapPhase(synthPh2 + (curNote * 1.004) / SR);
            subPh = WrapPhase(subPh + (curNote * 0.5) / SR);

            double saw1 = (synthPh1 * 2.0 - 1.0);
            double saw2 = (synthPh2 * 2.0 - 1.0);
            double fmTone = Math.Sin(2.0 * Math.PI * synthPh1 + fmMod);
            double rawSyn = (saw1 * 0.34 + saw2 * 0.34 + fmTone * 0.48 + Math.Sin(2.0 * Math.PI * subPh) * 0.22) * synthEnv * synAtk * curAccent;

            // Bar-based hypnotic filter automation (slow tension arc!)
            double barFrac = (double)effBar / BARS;
            double arc = 0.0;
            if (effBar < 8) arc = effBar / 8.0 * 0.38;
            else if (effBar < 16) arc = 0.38 + (effBar - 8) / 8.0 * 0.42;
            else if (effBar < 24) arc = 0.85 + Math.Sin((effBar - 16) / 8.0 * Math.PI) * 0.15;
            else arc = 0.72 * (1.0 - (effBar - 24) / 8.0 * 0.55);

            double lfo = 0.5 + 0.5 * Math.Sin(2.0 * Math.PI * globalTick / (SR * secPerBeat * 16.0));
            double cutoffBase = 175.0 + arc * 1550.0 + lfo * 340.0 + curAccent * 580.0 * synthEnv;
            double qRes = isPeak ? 2.6 : 1.9;

            double sLpL, sBpL, sHpL, sLpR, sBpR, sHpR;
            synthSvfL.Process(rawSyn, cutoffBase * 0.96, qRes, out sLpL, out sBpL, out sHpL);
            synthSvfR.Process(rawSyn, cutoffBase * 1.05, qRes, out sLpR, out sBpR, out sHpR);

            // Stereo ping-pong dotted-8th delay
            double dlInL = dlyL.Read();
            double dlInR = dlyR.Read();
            dlyL.Write(sLpL * 0.42 + dlInR * 0.46);
            dlyR.Write(sLpR * 0.42 + dlInL * 0.46);

            // Slight sidechain pump on synth so kick stays dominant
            double synSc = 0.55 + 0.45 * Clamp(beatPos / 0.35, 0.0, 1.0);
            double synGain = isOutro ? 0.32 : (isPeak ? 0.46 : 0.38);
            double synL = FastTanh((sLpL + sBpL * 0.25 + dlInL * 0.55) * 1.15) * synSc * synGain;
            double synR = FastTanh((sLpR + sBpR * 0.25 + dlInR * 0.55) * 1.15) * synSc * synGain;

            // --- 4. TR-909 Metallic Hi-Hats ---
            double hatOut = 0.0;
            if (tHat < 0.30 && hatVel > 0.0)
            {
                double sqSum = 0.0;
                for (int h = 0; h < 6; h++)
                {
                    hatPh[h] = WrapPhase(hatPh[h] + hatFreqs[h] / SR);
                    sqSum += (hatPh[h] < 0.5) ? 1.0 : -1.0;
                }
                double nH = (rng.NextDouble() * 2.0 - 1.0) * 0.45;
                double hEnv = Math.Exp(-tHat / hatDecay);
                double hLp, hBp, hHp;
                hatSvf.Process(sqSum * 0.16 + nH, 7400.0, 1.2, out hLp, out hBp, out hHp);
                hatOut = hHp * hEnv * hatVel * 0.26;
            }

            // --- 5. Industrial Metallic Warehouse Clang ---
            double clangOut = 0.0;
            if (tClang < 0.32 && clangVel > 0.0)
            {
                clangPh1 = WrapPhase(clangPh1 + 312.0 / SR);
                clangPh2 = WrapPhase(clangPh2 + 547.0 / SR);
                clangPh3 = WrapPhase(clangPh3 + 811.0 / SR);
                double ring = Math.Sin(2.0 * Math.PI * clangPh1 + Math.Sin(2.0 * Math.PI * clangPh2) * 2.2)
                            + 0.4 * Math.Sin(2.0 * Math.PI * clangPh3);
                double cEnv = Math.Exp(-tClang / 0.075);
                double cLp, cBp, cHp;
                clangSvf.Process(ring * cEnv, 1450.0 + (effBar % 4) * 240.0, 2.8, out cLp, out cBp, out cHp);
                clangOut = cBp * clangVel * 0.20;
            }

            // --- 6. Tension Noise Sweep Risers (bar 7 and bar 15) ---
            double riser = 0.0;
            if (effBar == 7 || effBar == 15)
            {
                double rProg = (double)sampleInBar / samplesPerBar;
                double rNoise = rng.NextDouble() * 2.0 - 1.0;
                double rLp, rBp, rHp;
                riserSvf.Process(rNoise, 320.0 + rProg * rProg * 5200.0, 2.2, out rLp, out rBp, out rHp);
                riser = rBp * rProg * rProg * 0.19;
            }

            // --- 7. Cavernous Stereo Warehouse Reverb ---
            double revInL = synL * 0.45 + hatOut * 0.28 + clangOut * 0.65 + riser * 0.80;
            double revInR = synR * 0.45 + hatOut * 0.32 + clangOut * 0.55 + riser * 0.80;
            double revL = 0.0, revR = 0.0;
            for (int c = 0; c < 4; c++)
            {
                revL += combsL[c].Process(revInL);
                revR += combsR[c].Process(revInR);
            }
            revL = apL2.Process(apL1.Process(revL * 0.24));
            revR = apR2.Process(apR1.Process(revR * 0.24));

            // --- Sum Stereo Bus ---
            double mixL = kick + rumble + synL + hatOut * 0.85 + clangOut * 0.65 + riser * 0.70 + revL * 0.28;
            double mixR = kick + rumble + synR + hatOut * 1.05 + clangOut * 1.00 + riser * 0.80 + revR * 0.28;

            // DC-offset blocker (~15 Hz HP)
            double yL = mixL - dcInL + 0.9978 * dcOutL; dcInL = mixL; dcOutL = yL;
            double yR = mixR - dcInR + 0.9978 * dcOutR; dcInR = mixR; dcOutR = yR;

            // Gentle master analog glue saturation
            yL = FastTanh(yL * 1.06);
            yR = FastTanh(yR * 1.06);

            if (n >= warmSamples)
            {
                int oi = n - warmSamples;
                outL[oi] = yL;
                outR[oi] = yR;
            }

            kickAge++; synthAge++; hatAge++; clangAge++;
            globalTick += 1.0;
        }

        // Peak normalize to -0.8 dBFS (0.912)
        double peak = 0.0001;
        for (int i = 0; i < outSamples; i++)
        {
            double aL = Math.Abs(outL[i]);
            double aR = Math.Abs(outR[i]);
            if (aL > peak) peak = aL;
            if (aR > peak) peak = aR;
        }
        double norm = 0.912 / peak;

        // Micro-crossfade seam (first 48 samples) for absolute click-free loop wrap
        int fadeN = 48;
        for (int i = 0; i < fadeN; i++)
        {
            double a = (double)i / fadeN;
            outL[i] = outL[i] * a + outL[outSamples - fadeN + i] * (1.0 - a);
            outR[i] = outR[i] * a + outR[outSamples - fadeN + i] * (1.0 - a);
        }

        // RMS stats per 8-bar section
        double[] secRms = new double[4];
        int secLen = outSamples / 4;
        for (int s = 0; s < 4; s++)
        {
            double sum = 0.0;
            int st = s * secLen;
            for (int i = st; i < st + secLen; i++)
            {
                double vL = outL[i] * norm;
                double vR = outR[i] * norm;
                sum += 0.5 * (vL * vL + vR * vR);
            }
            secRms[s] = Math.Sqrt(sum / secLen);
        }

        // Write 16-bit Stereo PCM WAV
        using (FileStream fs = new FileStream(path, FileMode.Create, FileAccess.Write))
        using (BinaryWriter bw = new BinaryWriter(fs))
        {
            int dataBytes = outSamples * 4;
            bw.Write(new char[] { 'R', 'I', 'F', 'F' });
            bw.Write(36 + dataBytes);
            bw.Write(new char[] { 'W', 'A', 'V', 'E' });
            bw.Write(new char[] { 'f', 'm', 't', ' ' });
            bw.Write(16);
            bw.Write((short)1); // PCM
            bw.Write((short)2); // Stereo
            bw.Write(SR);
            bw.Write(SR * 4);
            bw.Write((short)4);
            bw.Write((short)16);
            bw.Write(new char[] { 'd', 'a', 't', 'a' });
            bw.Write(dataBytes);

            for (int i = 0; i < outSamples; i++)
            {
                int sL = (int)Math.Round(Clamp(outL[i] * norm, -1.0, 1.0) * 32767.0);
                int sR = (int)Math.Round(Clamp(outR[i] * norm, -1.0, 1.0) * 32767.0);
                bw.Write((short)sL);
                bw.Write((short)sR);
            }
        }

        double dur = (double)outSamples / SR;
        return string.Format("OK dur={0:F2}s prePeak={1:F3} normPeak=0.912 RMS=[{2:F3}, {3:F3}, {4:F3}, {5:F3}]",
            dur, peak, secRms[0], secRms[1], secRms[2], secRms[3]);
    }
}
'@

Add-Type -TypeDefinition $code -Language CSharp
$res = [BerlinTechnoSynth]::Render($outWav)
$fi = Get-Item $outWav
Write-Output "$res | size=$([math]::Round($fi.Length / 1MB, 2)) MB | file=$outWav"
