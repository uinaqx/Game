"""衔风九渡 · original courier music. Run with python work/studio/cloudpost.py.

Six eighth notes per bar, grouped first as 3+3 and later as 2+2+2. A low
bowed passage in the middle gives the flutes time to take breath. In the
reprise, the lute plays the opening call against the high flute variation.
"""
from chamber import Ensemble, skin, tick, shimmer, master

# Each solo entry gives onset, MIDI pitch, length in eighth notes and optional
# pitch of the attack relative to the note (semitones for flute and erhu).
CALL = [
 [(0, 67, 1.63), (1.94, 69, .68), (2.97, 74, 2.47)],
 [(.06, 71, 1.61), (1.99, 69, .71), (3.23, 67, 1.8)],
 [(0, 64, 2.14), (2.61, 67, .88), (3.92, 71, 1.53)],
 [(.13, 69, 3.76), (4.91, 62, .58)],
 [(0, 64, .89), (1.09, 67, 1.71), (3.13, 72, 2.11)],
 [(.06, 71, .92), (1.12, 69, .63), (2, 67, 2.84)],
 [(.44, 66, .76), (1.52, 69, 1.03), (3.17, 74, 2.4)],
 [(0, 69, 3.07), (4.12, 71, .62), (5.01, 74, .69)]
]
FIRST = [
 [(.08, 74, 1.51, -1), (1.95, 76, .69), (2.98, 79, 2.57, -2)],
 [(0, 76, 1.46), (1.94, 74, .67), (2.97, 71, 1.33), (4.94, 69, .63)],
 [(.1, 67, 2.34), (2.98, 69, .72), (4.03, 72, 1.17, -1)],
 [(0, 69, 3.68, 2), (4.97, 71, .62)],
 [(.1, 74, 2.28), (3, 71, .85), (4.12, 67, 1.32)],
 [(.05, 66, .79), (1.05, 67, .67), (1.97, 71, 2.23, -1), (4.96, 74, .61)],
 [(.14, 76, 1.92, -1), (2.51, 74, .58), (3.16, 72, 1.86)],
 [(0, 69, 4.27)]
]
SECOND = [
 [(0, 71, .82), (1.12, 74, 1.56), (3.1, 79, 1.93, -1)],
 [(.04, 81, 1.68), (2.14, 79, .51), (3.01, 76, 1.04), (4.45, 74, .74)],
 [(0, 76, 2.54, -1), (3.23, 71, 1.28), (4.99, 67, .57)],
 [(.01, 66, 2.05), (2.83, 69, .95), (4.13, 71, 1.22)],
 [(.19, 72, 3.71, -2), (4.44, 74, .63), (5.19, 76, .49)],
 [(.02, 79, 2.51), (3.28, 76, .76), (4.32, 74, .88)],
 [(.01, 69, 1.55), (2.13, 71, .61), (3.06, 74, 2.49, -1)],
 [(0, 67, 3.23, 1)]
]
GLIDE = [
 [(.24, 64, 4.26, -2), (5.03, 67, .78)],
 [(0, 69, 2.39, -2), (2.74, 67, 2.31)],
 [(.14, 62, 3.88, 1), (4.31, 59, 1.16)],
 [(.17, 57, 3.51)],
 [(.64, 59, 1.16), (2.03, 64, 3.16, -3)],
 [(.17, 67, 3.19, -1), (4.11, 69, 1.52)],
 [(0, 72, 2.42, -2), (3.04, 69, 1.11), (4.85, 67, .94)],
 [(.04, 66, 4.03, 2)]
]
SPLIT = [
 [(.06, 66, 1.21), (2, 71, 1.46), (4.07, 74, 1.39)],
 [(0, 76, 1.47, -1), (2.11, 71, 1.18), (4.04, 67, .96)],
 [(.23, 64, .69), (1.16, 67, .61), (2.05, 72, 1.39), (4.19, 76, 1.43)],
 [(.03, 74, 3.2), (4.15, 71, 1.19, 1)],
 [(.02, 72, 1.38), (2.01, 69, 1.39), (4.1, 67, 1.52)],
 [(0, 64, 2.98, 2), (4.05, 67, .75), (5.11, 71, .59)],
 [(.05, 72, 1.29), (1.96, 76, 1.38), (4.12, 79, 1.39, -1)],
 [(0, 81, 2.28), (3.19, 76, .7), (4.33, 74, .97)]
]
ASCENT = [
 [(.12, 71, 1.83, -2), (2.41, 74, .68), (3.31, 79, 1.79)],
 [(.11, 76, 2.38), (3.07, 72, .68), (4.07, 74, 1.27)],
 [(0, 69, .81), (1.08, 74, .73), (2.1, 76, .68), (3.14, 81, 2.17, -2)],
 [(0, 79, 3.07), (3.84, 76, 1.12)],
 [(.13, 72, 1.95), (2.61, 76, .65), (3.47, 79, 1.7)],
 [(0, 83, 1.67, -1), (2.03, 81, .55), (3.07, 79, 1.57), (5, 76, .72)],
 [(.13, 74, 2.11), (2.97, 69, 2.05)],
 [(.44, 66, .97), (1.99, 69, 1.21), (3.47, 74, 1.72, -2)]
]
LAND = [
 [(0, 76, 3.56), (4.06, 74, 1.41)],
 [(.13, 71, 2.41, 1), (3.32, 66, 1.48)],
 [(.42, 67, 3.47, -1), (4.41, 64, .83)],
 [(.19, 62, 3.17)],
 [(1.37, 64, 1.08), (3.14, 69, 1.97, -2)],
 [(.1, 67, 2.47), (3.22, 62, 1.39)],
 [(.23, 59, 1.69), (2.14, 57, 2.53)],
 []
]

# Bass and three strings. The third voice is deliberately omitted on several
# downbeats, leaving room for the melody to resolve the suspended fourth.
VOICING = {'G': (43,50,55,59), 'D': (38,45,54,57), 'Em': (40,47,55,59),
           'C': (36,43,52,55), 'Bm': (35,42,50,54), 'Am': (33,40,48,55)}
HARMONY = [
 'G G Em D C G D D', 'G Em C D G Bm C D', 'G D Em Bm C G D G',
 'Em C G D Em C Am D', 'Bm Em C G Am Em C D', 'G C D Em C G D D',
 'G Em C D G Bm C D', 'Em Bm C G Am G D D'
]


def score():
    # Eighth-note rubato is shared by all players. The hand drums lead the
    # downbeat a little, while the melody is freer over the final notes.
    lengths = [1.134, 1.083, 1.057, 1.264, 1.143, 1.052, 1.027, 1.211]
    pulse = [.997, .973, 1.014, 1.032, .986, .967, .984, 1.098]
    bars = [length * k for length in lengths for k in pulse]
    music = Ensemble(6, bars, 80347)
    note, hit, rand = music.note, music.add, music.rng
    chord = [VOICING[k] for row in HARMONY for k in row.split()]
    level = [.74, .93, 1.04, .62, .82, 1.04, 1.13, .82]
    melody = [CALL, FIRST, SECOND, GLIDE, SPLIT, ASCENT, FIRST, LAND]
    for bar, (root, fifth, mid, top) in enumerate(chord):
        sec, j = divmod(bar, 8)
        level_bar = level[sec] * (1 - .064 * (j in [3, 7])) * (1 if bar < 60 else .87)
        triple = 32 <= bar < 40
        breath = bar in (7, 23, 31, 47, 59, 63)
        # The first phrase is a loose exchange. Two players shadow the
        # reprise in opposite registers with different attack lengths.
        solo = ['pipa','dizi','dizi','erhu','erhu','dizi','dizi','erhu'][sec]
        for index, event in enumerate(melody[sec][j]):
            at, pitch, length, *slide = event
            strong = index == 0 or length > 1.55
            gain = (.53 if sec == 0 else .46 if solo == 'dizi' else .51) * (1 if strong else .84)
            if sec == 3:
                gain *= .91
            if sec == 6 and j in (2, 4, 6) and index == 0:
                note('dizi',bar,at-.474,pitch-2,.361,.231,.088)
            note(solo,bar,at,pitch,length,gain,.09,slide[0] if slide else 0,.011)
            if sec in (2, 5, 6) and strong:
                note('pipa',bar,at,pitch-12,length*.74,.261,-.35,9)
            if sec == 6 and j < 6 and length > 1.6:
                note('erhu',bar,at+.13,pitch-12,length*.79,.213,.27,-1)
            if sec == 3 and length > 2.7:
                note('harmonic',bar,at+.44,pitch+12,3.94,.224,.61)
        if sec == 0 and j in (1,3,5,7):
            note('dizi',bar,2.97,[74,69,79,74][j//2],1.773,.299,.23,-1)
        if sec == 6 and j in (1, 3, 5, 7):
            for n, (at, pitch, length) in enumerate(CALL[j]):
                note('pipa',bar,at,pitch-12,length,.254 if n==0 else .159,-.47,13)
        # Breath support and a moving bass under the picked figures.
        if not (bar == 0 or bar > 61):
            note('bow',bar,.051,root,5.57,.283*level_bar,-.21)
            if sec not in (0, 3, 7):
                note('bow',bar,.216,mid,5.16,.144*level_bar,.47)
        note('qin',bar,.02,root,3.81,.432*level_bar,-.14,11)
        if not breath and sec != 3:
            note('pipa',bar,4 if triple else 3,fifth,1.72,.318*level_bar,-.29)
        # No two adjacent comping patterns are identical. The bow alone
        # carries the middle section except for a few short hammer answers.
        if sec != 3 and bar < 61:
            figure = ((0,1,2,3,2,1), (1,2,3,1,3,2), (0,2,1,3,1,2), (1,3,2,1,2,3))[bar%4]
            for k, voice in enumerate(figure):
                if (k==0 and j%2==0 or breath and k>2 or sec in (0,7) and k in (1,4)):
                    continue
                n = chord[bar][voice] + 12
                accent = 1 if k in ([0,2,4] if triple else [0,3]) else .71
                note('pipa',bar,k+.052,n,.96,.207*accent*level_bar,-.52,6)
        if sec == 3 or j in (1,4,7) or sec in (5,6):
            for k, n in enumerate((mid,top,mid+7)):
                if breath and k==1:
                    continue
                off = (1.54,3.917,4.96)[k] if not triple else (1.04,2.99,5.02)[k]
                note('yangqin',bar,off,n+12,1.438,(.098 if sec==3 else .156)*level_bar,.51)
        if bar in (6,14,22,30,38,46,54):
            # Four-finger roll, alternating inward and outward strokes.
            for k, off in enumerate([3.13,3.51,3.87,4.29,4.73,5.09,5.52]):
                note('pipa',bar,off,top+12,.397,(.076+.017*k)*level_bar,-.49 if k%2 else -.38)
        if bar in (0, 8, 16, 24, 32, 40, 48, 56):
            note('bell',bar,0,root+24,8.44,.122*level_bar,.47)
            if sec in (1, 2, 4, 5, 6):
                hit(shimmer(rand,1.12,True),bar,0,.076*level_bar,-.47,.74,-1.12)
                hit(shimmer(rand,1.276),bar,0,.105*level_bar,.52,.52)
        # Drums move from two compound beats to three cross accents, then
        # disappear on the glide. Stick taps answer from the opposite side.
        if sec == 3 or bar > 61:
            if j in (0, 4):
                hit(skin(rand,54,1.29),bar,0,.387,.07)
            continue
        strikes = [(0,1), (3,.67)]
        if triple:
            strikes = [(0,1), (2,.72), (4,.79)]
        elif j in (2, 6) and sec != 0:
            strikes = [(0,1), (2.46,.51), (3.18,.74), (5.05,.35)]
        elif j%4 == 3:
            strikes = [(0,1), (1.54,.42), (3,.67)]
        for k, (at, gain) in enumerate(strikes):
            if breath and k and sec==7:
                continue
            low = k == 0
            z = skin(rand,rand.uniform(54,58) if low else rand.uniform(101,117),1 if low else .704)
            hit(z,bar,at,.691*gain*level_bar,-.12 if low else .26,.279,rand.uniform(-.014,.003))
        if sec in (1, 2, 4, 5, 6) and not breath:
            for k in [1.96,4.83] if not triple else [1,3,5]:
                hit(tick(rand,rand.uniform(488,619)),bar,k,.172*level_bar,.472,.43)
            if j%2:
                hit(shimmer(rand,.32),bar,3.13,.064*level_bar,-.52,.26)
        if bar in (7, 15, 31, 39, 47, 55):
            for k, at in enumerate([3.12,3.93,4.35,4.76,5.19,5.62]):
                hit(skin(rand,146-k*8,.481),bar,at,.119+.058*k,(-1)**k*.36,.39)
    music.hall(2.24,.398)
    master('cloudpost',music.mix,.114,'144k')


if __name__ == '__main__':
    score()
