"""The sound of the islands, synthesized without samples or a network.

Five looping textures are played on demand, one at a time. Short gestures in
the workday bank match the lengths of movements in citizens.js. Each cell
lasts 1.04 seconds; the onset is aligned to a foot, hand or tool contact.
"""
from chamber import R, np, tau, times, band, ramp, mix, master, bronze
from interface import bristles, paper, porcelain, wood


class Place:
    def __init__(self, length, seed):
        self.length = length
        self.rng = np.random.default_rng(seed)
        self.t = times(length)
        self.w = np.zeros((len(self.t), 2), np.float32)

    def add(self, z, at, gain, pan=0):
        mix(self.w, z, at, gain, pan)

    def air(self, low, high, rate, strength, flicker=.37):
        # Uncorrelated left and right air with slow coherent pressure changes.
        a = tau * self.t / self.length
        for side in (-1, 1):
            pressure = .74 + flicker * (.69*np.sin(a*rate + side*.38) +
                                          .37*np.sin(a*(rate+1) + side*1.07) +
                                          .23*np.sin(a*(rate*4+1) + side*2.17))
            self.add(band(self.rng,self.t,low,high)*pressure,0,strength,.814*side)

    def finish(self, name, size=.13, level=.053):
        # A few early reflections from the opposite side of the space.
        for at, amount in ((.053,.86),(.117,.49),(.237,.27),(.584,.19)):
            self.w += size*amount*np.roll(self.w[:,::-1], round(at*R), axis=0)
        master('air_'+name,self.w,level,'96k')


def grove():
    place = Place(15.36, 72619)
    rng = place.rng
    place.air(271, 773, 3, .227)
    place.air(1017, 2640, 4, .163, .556)
    place.air(3112, 7028, 5, .073, .611)
    # A branch lifts, then several groups of leaves rub past one another.
    # The nearby hollow stems are a separate, spatialized one-shot.
    for _ in range(21):
        at, side = rng.uniform(0,place.length), rng.uniform(-.73,.73)
        width = rng.uniform(.34,1.51)
        for j in range(rng.integers(4,11)):
            duration = rng.uniform(.038,.231)
            t = times(duration)
            center = rng.uniform(1540,4127)
            noise = band(rng,t,center*.71,center*1.65)
            rustle = noise*ramp(t/(duration*.36))*ramp((duration-t)/(duration*.63))
            place.add(rustle, at+rng.random()*width, rng.uniform(.057,.264), side+rng.uniform(-.19,.19))
    for _ in range(5):
        duration = rng.uniform(.32,.79)
        t = times(duration)
        y = band(rng,t,491,1640) + .316*band(rng,t,1956,5791)
        flex = np.sin(tau*(8.31*t+6.18*t*t))
        place.add(y*(.65+.24*flex)*np.sin(np.pi*t/duration)**2,
                  rng.uniform(0,place.length),.49,rng.uniform(-.83,.83))
    place.finish('grove', .078, .046)


def ridge():
    place = Place(18.17, 16843)
    rng = place.rng
    place.air(73, 201, 3, .416, .573)
    place.air(235, 538, 2, .348, .511)
    place.air(803, 1781, 5, .115, .392)
    # Air crosses a cut in the parapet and narrow banner ties. The pitch is
    # unstable: the wind is audible without sounding like another melody.
    for when, f, side, duration in [(1.3,354,.49,4.49),(6.11,562,-.67,3.41),
                                     (9.41,293,.31,5.18),(13.39,466,-.47,4.39)]:
        t = times(duration)
        v = np.sin(np.pi*t/duration)**2
        ph = tau*f*(t-.013*np.sin(t*2.81)-.0041*np.sin(t*7.16))
        edge = np.sin(ph) + .268*np.sin(ph*1.019) + band(rng,t,f*.94,f*1.17)*.93
        place.add(v*edge,when,.164,side)
    for _ in range(9):
        t=times(.74)
        flap=.5+.5*np.sin(tau*(4.21*t+1.38*t*t))
        z=band(rng,t,166,971)*flap**2*ramp(t/.21)*ramp((.74-t)/.34)
        place.add(z,rng.uniform(0,place.length),.42,rng.uniform(-.85,.85))
    place.finish('ridge', .198, .053)


def market():
    place = Place(19.26, 19935)
    rng = place.rng
    place.air(169, 473, 4, .078)
    place.air(766, 1871, 5, .043)
    # A distant crowd bed, synthesized as scattered short vowel resonances.
    # No words, recordings or additional character voices.
    for _ in range(14):
        base = rng.uniform(107,231)
        side = rng.uniform(-.83,.83)
        at = rng.uniform(-2,1.2)
        while at < place.length:
            group = rng.uniform(.046,.117)
            for _ in range(rng.integers(2,6)):
                duration = rng.uniform(.149,.394)
                t = times(duration)
                f = base*rng.uniform(.87,1.13)
                ph = tau*f*(t + .0036*np.sin(17*t) + rng.uniform(-.18,.133)*t*t)
                f1,f2 = rng.choice([(341,1129),(439,1460),(632,1190),(554,1863)])
                slope = ramp(t/(duration*.73))
                y = np.zeros_like(t)
                for n in range(1,12):
                    start = np.exp(-((n*f-f1)/213)**2)+.37*np.exp(-((n*f-f2)/242)**2)
                    end = np.exp(-((n*f-f1*.79)/212)**2)+.31*np.exp(-((n*f-f2*1.16)/276)**2)
                    p = start + (end - start) * slope
                    y += p * np.sin(ph*n + .514*n)
                y += band(rng,t,313,1684)*.334
                y *= ramp(t/.078)*ramp((duration-t)/.139)
                place.add(y,at,group*rng.uniform(.74,1.12),side)
                at+=duration*rng.uniform(.89,1.24)
            at+=rng.uniform(.74,2.91)
    # Kitchen steam and distant stall fittings. Near utensils are triggered
    # by the cook's and the tea drinker's actual gestures.
    for at in [.77, 6.13, 12.52, 16.31]:
        t=times(1.84)
        z=band(rng,t,1170,4163)*ramp(t/.261)*ramp((1.84-t)/1.43)
        place.add(z,at,.069,rng.uniform(-.81,.81))
    for _ in range(17):
        t = times(.29)
        z = wood(rng,t,rng.uniform(155,359)) if rng.random()<.69 else porcelain(rng,t,rng.uniform(537,824),.264)
        place.add(z,rng.uniform(0,place.length),rng.uniform(.184,.49),rng.uniform(-.91,.91))
    place.finish('market', .391, .053)


def trench():
    place = Place(21.84, 47831)
    rng = place.rng
    place.air(57, 162, 3, .179)
    place.air(214, 698, 5, .092)
    # Long, receding calls. Different arrival times on each side suggest
    # distance underneath the much closer surface of rising bubbles.
    for at, f, direction, duration, pan in [
            (1.96,171,1,4.91,-.53),(6.78,211,-1,3.69,.33),
            (11.29,107,1,5.61,.496),(16.31,149,-1,4.017,-.36)]:
        t=times(duration)
        u=t/duration
        glide=direction*.25*np.sin(np.pi*(u-.33)) + .014*np.sin(t*7.22)
        ph=tau/R*np.cumsum(f*(1+glide),dtype=np.float64)
        mist=band(rng,t,f*1.36,f*2.11)*.14
        v=(np.sin(ph)+.36*np.sin(ph*2.012)+.131*np.sin(ph*3.027)+mist)
        v*=ramp(u/.26)*ramp((1-u)/.53)*(.88+.094*np.sin(t*6.25))
        place.add(v,at,.33,pan)
        place.add(v,at+.293,.102,-pan)
    for _ in range(19):
        side = rng.uniform(-.89,.89)
        at = rng.uniform(0,place.length)
        for j in range(rng.integers(3,8)):
            t = times(.144)
            v = np.sin(tau*rng.uniform(248,653)*(t+.967*t*t))
            v = (v+.161*band(rng,t,311,1350))*ramp(t/.003)*np.exp(-t*42)
            place.add(v,at+j*rng.uniform(.069,.171),rng.uniform(.075,.167),side)
    place.finish('trench', .516, .056)


def flight():
    place = Place(9.68, 70413)
    rng = place.rng
    place.air(97, 338, 3, .41, .18)
    place.air(331, 1142, 6, .493, .239)
    place.air(1436, 5273, 5, .136, .27)
    # The underlying airflow stays steady. Feather fringes pulse separately
    # on each wing, then the game changes the airspeed and banking angle.
    for side in (-1,1):
        for k in range(25):
            duration=rng.uniform(.107,.324)
            t=times(duration)
            flutter=.59+.4*np.sin(tau*(17*t+9*t*t)+side)
            fringe=band(rng,t,873,4119)+.344*band(rng,t,4217,7540)
            z=fringe*(.494+.506*flutter)*np.sin(np.pi*t/duration)**2
            place.add(z,(k+.19*side)*place.length/25 + rng.uniform(-.139,.118),
                      rng.uniform(.103,.326),side*.83)
    place.finish('flight', .054, .056)


def workday():
    rng = np.random.default_rng(17873)
    t = times(1.04)
    pieces=[]
    for job in ('pour','bowl','write','cloth','letter','net','scale','bamboo'):
        w=np.zeros((len(t),2),np.float32)
        def add(z, at, gain, pan=0):
            mix(w,z,at,gain,pan,False)
        if job=='pour':
            # A filling bowl resonates higher as the remaining air shrinks.
            pour=ramp(t/.094)*ramp((.657-t)/.189)
            stream=band(rng,t,261,2107)*(.81+.146*np.sin(24.7*t)+.077*np.sin(t*59.4))
            chamber=np.sin(tau*(318*t+124*t*t+.0014*np.sin(37*t)))
            add((stream+.412*chamber)*pour,.014,.083)
            for i in range(97):
                s=times(.079)
                at=rng.uniform(.02,.718)
                f=rng.uniform(226,1047)*(1+.611*at)
                v=np.sin(tau*f*(s+1.17*s*s))*ramp(s/.0014)*np.exp(-s*128)
                add(v,at,rng.uniform(.056,.23),rng.uniform(-.33,.33))
            add(porcelain(rng,t,712,.21),.636,.142,-.174)
        elif job=='bowl':
            add(wood(rng,t,209),.011,.607)
            add(porcelain(rng,t,644,.444),.007,.592)
            add(porcelain(rng,t,967,.271),.044,.211,.21)
            add(bristles(rng,t,.281),.081,.098)
        elif job=='write':
            add(bristles(rng,t,.337,.24),.008,.309,-.17)
            add(bristles(rng,t,.199,.411),.274,.289,.182)
            add(bristles(rng,t,.149,.41),.443,.162,.233)
        elif job=='cloth':
            add(wood(rng,t,123),.007,.461)
            add(band(rng,t,128,851)*np.exp(-t*22),.007,.688)
            add(bristles(rng,t,.281,.273),.037,.347)
            add(bristles(rng,t,.196,.321),.219,.132,.19)
        elif job=='letter':
            add(paper(rng,t,.279),.002,.417,-.29)
            add(paper(rng,t,.354),.132,.319,.216)
            add(bristles(rng,t,.167,.39),.454,.091)
        elif job=='net':
            add(bristles(rng,t,.421,.122),.017,.209,-.24)
            for i in range(3):
                add(wood(rng,t,321+i*114),.112+i*.061,.277,.169)
            v=np.sin(tau*184*(t+.0009*np.sin(t*84)))*np.exp(-t*14)*ramp(t/.004)
            add(v,.279,.416,.26)
        elif job=='scale':
            add(bristles(rng,t,.301,.68),.014,.151)
            add(bronze(rng,538,.671),.129,.326,-.167)
            add(bronze(rng,851,.397),.191,.199,.156)
            add(wood(rng,t,211),.136,.412)
        else:
            for i, at in enumerate([.004,.121,.351,.439]):
                add(wood(rng,t,[317,481,277,393][i]),at,[.696,.349,.45,.261][i],(-1)**i*.239)
            add(bristles(rng,t,.711,.83),.018,.074)
        w *= ramp(t/.003)[:,None]*ramp((1.04-t)/.081)[:,None]
        w *= min(.087/np.std(w),.84/np.max(abs(w)))
        pieces.append(w)
    audio=np.concatenate(pieces)
    master('ink_workday',audio,float(np.std(audio)),'104k',False)


if __name__=='__main__':
    grove();ridge();market();trench();flight();workday()
