# Baut design/index.html aus den Bildern von tools/design.js
import json, os
import numpy as np
from PIL import Image
W = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'design')
C = [  # id, Name, Feld, Ebene, Rolle, Gestalt, Tod
 ('knight', 'Nashornritter', '#4a6db8', 'Boden', 'Zäher Nahkämpfer, hält die Mitte', 'Stures Nashorn in blankem Plattenpanzer, mit Schwert und Schild. Das Horn ist sein ganzer Stolz.', 'Funken sprühen, dann kippt er scheppernd um.'),
 ('archers', 'Fuchsschützen', '#3f8a5c', 'Boden', 'Zwei Füchse gegen Boden und Luft', 'Große Ohren, buschiger Schwanz, Schal in Teamfarbe und ein geschnitzter Bogen.', 'Verschwinden in einem Wirbel aus Herbstlaub.'),
 ('imps', 'Pilzbande', '#7a4fb0', 'Boden', 'Fünf freche Giftpilze mit Keulen', 'Hut in Teamfarbe, grimmiges Gesicht und eine Stachelkeule, die fast zu schwer ist.', 'Zerplatzen in einer Sporenwolke.'),
 ('witch', 'Eulenmagierin', '#8a4fa8', 'Boden', 'Blitze mit Flächenschaden', 'Runde Eule mit Spitzhut, weitem Gewand und einem Stab mit leuchtender Kugel.', 'Ein letzter Blitz schlägt in sie ein.'),
 ('golem', 'Moosgolem', '#4f8a3a', 'Boden', 'Läuft stur auf Türme zu', 'Schwere Felsbrocken, weiches Moos, kleine Pilze und ein Keimling auf dem Kopf. In der Brust glüht der Kern.', 'Zerbricht in Steine und Blätter.'),
 ('stomper', 'Gorillabrecher', '#c2663a', 'Boden', 'Schockwellen gegen Boden und Untergrund', 'Breiter Gorilla mit orangem Irokesen, Stachelschulter und einem riesigen Steinhammer.', 'Fällt wie ein Baum, der Hammer splittert.'),
 ('harpoon', 'Walrossharpunier', '#2f86a8', 'Boden', 'Trifft als Einziger alle drei Ebenen', 'Alter Kapitän mit Stoßzähnen, Schnurrbart, Ringelhemd und Harpunenbüchse.', 'Geht mit einem großen Platscher zu Boden.'),
 ('drake', 'Glutdrache', '#c2482c', 'Luft', 'Speit Feuerbälle', 'Orangefarbener Drache mit Hörnern und Flughaut in Teamfarbe.', 'Stürzt trudelnd ab, das letzte Feuer schlägt heraus.'),
 ('bats', 'Flatterbande', '#5b4bb0', 'Luft', 'Fünf bissige Fledermäuse', 'Kugelrund, riesige Ohren, spitze Zähne und Flügel in Teamfarbe.', 'Trudeln zu Boden und verpuffen.'),
 ('balloon', 'Kugelfischballon', '#2f9a9a', 'Luft', 'Schwebt zum Turm und lässt es krachen', 'Ein aufgeblasener Kugelfisch trägt einen Holzkorb, darunter hängt eine schlecht gelaunte Bombe.', 'Dem Fisch geht die Luft aus, der Korb schlägt auf und explodiert.'),
 ('mole', 'Maulwurfgräber', '#b0803a', 'Untergrund', 'Gräbt sich unter der Front hindurch', 'Rosa Nase, Latzhose, Grubenhelm mit Lampe, Spitzhacke und ein Dampfkessel auf dem Rücken.', 'Dampf entweicht, dann platzt der Kessel.'),
 ('worm', 'Sandschlund', '#c2853a', 'Untergrund', 'Bricht hervor und beißt eine ganze Gruppe', 'Dicker Wurm mit riesigem Maul, Hörnern, violettem Rückenpanzer und Halsband in Teamfarbe.', 'Bäumt sich auf, peitscht und klatscht auf den Boden.'),
 ('driller', 'Bohrkäfer', '#6a5aa8', 'Untergrund', 'Unterirdisch direkt zum Turm', 'Sechsbeiniger Käfer mit Panzer in Teamfarbe, der seinen Bohrer als Nase trägt.', 'Der Bohrer fällt ab, Funken, dann fliegt er in die Luft.'),
 ('king', 'Löwenkönig', '#b8902c', 'Burg', 'Steht an der Kanone auf der Burg', 'Flammende Mähne, Krone mit Edelsteinen, Hermelinkragen und Umhang in Teamfarbe.', 'Geht mit seiner Burg unter.'),
 ('guard', 'Hasenwache', '#4f9a6a', 'Seitenturm', 'Schießt von den Seitentürmen', 'Wachsamer Hase mit langen Ohren, leichter Rüstung und Bogen.', 'Stürzt mit dem Turm.')]
def palette(id):
    a = np.asarray(Image.open(f'{W}/img/{id}-held.webp').convert('RGBA').resize((160, 160))).reshape(-1, 4).astype(float); p = a[a[:, 3] > 250][:, :3]; p = p[p.max(1) > 45]; r = np.random.default_rng(3); c = [p[r.integers(len(p))]]
    for _ in range(5): c.append(p[np.argmax(np.minimum(np.min([((p - q) ** 2).sum(1) for q in c], 0), 12000) * r.random(len(p)))])
    c = np.array(c)
    for _ in range(12): d = ((p[:, None] - c) ** 2).sum(2).argmin(1); c = np.array([p[d == i].mean(0) if (d == i).any() else c[i] for i in range(6)])
    return ['#%02x%02x%02x' % tuple(int(v) for v in c[i]) for i in np.argsort(-np.bincount(d, minlength=6))]
def blatt(i, c):
    id, n, col, eb, rolle, form, tod = c; L = ['Vorn', 'Seite', 'Rücken', 'Aktion', 'Aktion', 'Tod'] if id not in ('driller', 'balloon') else ['Vorn', 'Seite', 'Rücken', 'Aktion', 'Tod', 'Tod']
    pics = ''.join(f'<figure><img src="img/{id}-{k + 1}.webp" width="440" height="440" loading="lazy" alt="{n}, {l}"><figcaption>{l}</figcaption></figure>' for k, l in enumerate(L)); pal = ''.join(f'<i style="background:{p}" title="{p}"></i>' for p in palette(id))
    return f'<section id="{id}" style="--f:{col}"><div class="in"><img class="held" src="img/{id}-held.webp" width="900" height="900" {"" if i < 1 else "loading=lazy "}alt="{n} in Heldenpose"><div class="tx"><h2>{n}</h2><p class="ro"><b>{eb}</b> {rolle}</p><p>{form}</p><p><strong>Tod:</strong> {tod}</p><div class="pal" aria-label="Farbpalette">{pal}</div></div><div class="pics">{pics}</div></div></section>'
html = f'''<!DOCTYPE html><html lang="de"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Kreuzfeuer Charakterdesigns</title>
<meta name="claude:search" content="Entwurfsblätter für die 15 Figuren des Strategiespiels Kreuzfeuer: jede mit großer Heldenpose, Ansicht von vorn, Seite und Rücken, Aktions- und Todespose, Farbpalette und kurzer Beschreibung. Tierische 3D-Comicfiguren auf kräftigen Farbfeldern. Auch: Charakterbogen, character sheet, model sheet, Konzeptkunst.">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Lilita+One&family=Nunito:wght@500;800&display=swap"><style>
:root{{color-scheme:dark}}*{{box-sizing:border-box;min-width:0}}html{{scroll-behavior:smooth}}body{{margin:0;background:#17203a;color:#fff;font:500 17px/1.55 Nunito,system-ui,sans-serif;overflow-x:clip}}img{{max-width:100%;height:auto;display:block}}
header{{overflow:hidden;background:linear-gradient(#3f8fdc,#7cc3ee 62%,#8fbf4d 62.2%,#6da03a);padding:clamp(24px,4vw,52px) 0 0;text-align:center}}h1,h2{{font-family:"Lilita One",Nunito,sans-serif;font-weight:400;line-height:1.05;margin:0;text-shadow:0 3px 0 #17203a}}h1{{font-size:clamp(34px,6vw,52px)}}header p{{max-width:56ch;margin:12px auto 0;padding:0 16px;color:#0f1a33;font-weight:800}}header img{{width:min(1500px,118vw);max-width:none;margin:-3vw 50% 0;transform:translateX(-50%)}}
nav{{display:flex;gap:8px;overflow-x:auto;padding:12px 16px;background:#17203a;scrollbar-width:none}}nav a{{flex:none;color:#fff;text-decoration:none;font-weight:800;padding:10px 14px;border-radius:12px;background:#2a3761}}nav a:focus-visible{{outline:3px solid #ffd23d}}
section{{background:var(--f);background:linear-gradient(165deg,var(--f),color-mix(in srgb,var(--f) 62%,#17203a))}}.in{{max-width:1240px;margin:auto;padding:clamp(24px,4vw,56px) max(16px,4vw);display:grid;grid-template-columns:minmax(0,1.05fr) minmax(0,1fr);gap:8px clamp(20px,4vw,56px);align-items:center}}section:nth-of-type(even) .held{{order:2}}h2{{font-size:clamp(34px,5vw,50px)}}.tx p{{max-width:46ch;margin:12px 0 0}}.ro{{font-weight:800}}.ro b{{background:#17203a;border-radius:9px;padding:3px 10px;margin-right:6px}}
.pal{{display:flex;margin-top:20px;border:3px solid #17203a;border-radius:14px;overflow:hidden;max-width:420px}}.pal i{{flex:1;height:44px}}.pics{{order:3;grid-column:1/-1;display:grid;grid-template-columns:repeat(6,minmax(0,1fr));gap:10px}}figure{{margin:0;background:#17203a33;border-radius:16px;padding:6px 6px 10px;text-align:center;font-weight:800;font-size:15px}}
footer{{max-width:1240px;margin:auto;padding:32px max(16px,4vw) 56px}}@media(max-width:640px){{.in{{grid-template-columns:minmax(0,1fr)}}section:nth-of-type(even) .held{{order:0}}.held{{margin:-14px auto;width:88%}}.pics{{grid-template-columns:repeat(3,minmax(0,1fr))}}}}@media(prefers-reduced-motion:reduce){{html{{scroll-behavior:auto}}}}
</style></head><body><header><h1>Kreuzfeuer: die Truppe</h1><p>15 Figuren, gezeigt mit den 3D-Modellen aus dem Spiel. Blau und Rot sind Teamfarben und wechseln je nach Spieler.</p><img src="img/gruppe.webp" width="1800" height="900" alt="Alle Truppen nebeneinander"></header><nav aria-label="Figuren">{''.join(f'<a href="#{c[0]}">{c[1]}</a>' for c in C)}</nav>
<main>{''.join(blatt(i, c) for i, c in enumerate(C))}</main><footer>Alle Figuren und Texturen sind eigens für das Spiel gebaut. Die Bewegungen der zweibeinigen Figuren stammen von KayKit (CC0).</footer></body></html>'''
open(f'{W}/index.html', 'w').write(html); print(len(html) // 1024, 'KB')
