# Baut design/index.html aus den Bildern von tools/design.js
import json, os
import numpy as np
from PIL import Image
W = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'design')
C = [  # id, Name, Feld, Ebene, Rolle, Gestalt, Tod
 ('knight', 'Bastionswächter', '#3d5a80', 'Boden', 'Zäher Nahkämpfer, hält die Mitte', 'Geschlossener Helm mit Federbusch, Plattenrüstung und ein mannshoher Turmschild mit Bernsteinkern.', 'Der Kern im Schild flackert auf, dann bricht er scheppernd zusammen.'),
 ('archers', 'Obsidianschützen', '#4a4068', 'Boden', 'Zwei Schützinnen gegen Boden und Luft', 'Kapuze, langer Umhang, schwarzes Leder und Splitter aus Vulkanglas auf der Schulter.', 'Zerspringen in Obsidiansplitter und dunklen Rauch.'),
 ('imps', 'Knochenbande', '#4f5d4a', 'Boden', 'Fünf schnelle Klappergestelle', 'Echte Gerippe mit leuchtenden Augen, rostigen Klingen und zerschlissenem Schurz.', 'Zerfallen in einzelne Knochen.'),
 ('witch', 'Sturmheroldin', '#5a5a80', 'Boden', 'Blitze mit Flächenschaden', 'Hohe Strahlenkrone, langes Gewand und ein Stab mit kreisenden Ringen.', 'Ein letzter Blitz schlägt in sie ein.'),
 ('golem', 'Wurzelkoloss', '#4d5a35', 'Boden', 'Läuft stur auf Türme zu', 'Körper aus Borke, Moos und Basalt, dazu ein Geweih und glühendes Harz.', 'Zerbricht in Borke, Steine und Laub.'),
 ('stomper', 'Dombrecher', '#75543c', 'Boden', 'Schockwellen gegen Boden und Untergrund', 'Bulliger Krieger mit Kette, Bart und einem Hammer aus dem Stein einer Kathedrale.', 'Fällt wie ein Baum, der Hammer splittert.'),
 ('harpoon', 'Himmelslanzer', '#4a7590', 'Boden', 'Trifft als Einziger alle drei Ebenen', 'Flügelhelm, Federmantel und eine schwere Harpunenbüchse.', 'Geht in einer Wolke aus Federn zu Boden.'),
 ('drake', 'Aschewyvern', '#7d3f2c', 'Luft', 'Speit Feuerbälle', 'Langer Hals, Schuppen mit glühenden Rissen, Hörner und Flughaut in Teamfarbe.', 'Stürzt trudelnd ab, das letzte Feuer schlägt heraus.'),
 ('bats', 'Nachtschwärmer', '#4d3f58', 'Luft', 'Fünf bissige Fledermäuse', 'Struppiges Fell, lange Ohren, Reißzähne und glühende Augen.', 'Trudeln zu Boden und vergehen in Rauch.'),
 ('balloon', 'Kriegsballon', '#6f6248', 'Luft', 'Schwebt zum Turm und lässt es krachen', 'Geflickte Lederhülle im Seilnetz mit Rammsporn, darunter ein Holzboot mit Kessel und Bomben.', 'Die Hülle fällt in sich zusammen, das Boot schlägt auf und explodiert.'),
 ('mole', 'Kesselgräber', '#806338', 'Untergrund', 'Gräbt sich unter der Front hindurch', 'Maschinenarm, Dampfkessel auf dem Rücken, Schutzbrille und Spitzhacke.', 'Dampf entweicht, dann platzt der Kessel.'),
 ('worm', 'Sandschlund', '#80664a', 'Untergrund', 'Bricht hervor und beißt eine ganze Gruppe', 'Vierteiliges Maul voller Zähne, ledrige Ringe und Rückendornen in Wüstenfarben.', 'Bäumt sich auf, peitscht und klatscht auf den Boden.'),
 ('driller', 'Bohrpanzer', '#585c66', 'Untergrund', 'Unterirdisch direkt zum Turm', 'Genietetes Eisen auf Ketten, glühender Sehschlitz, Dornen und ein mächtiger Bohrer.', 'Der Bohrer fällt ab, Funken, dann fliegt er in die Luft.'),
 ('king', 'König', '#80692c', 'Burg', 'Steht an der Kanone auf der Burg', 'Krone, weißer Bart, Brustpanzer und langer Umhang in Teamfarbe.', 'Geht mit seiner Burg unter.'),
 ('guard', 'Turmwächterin', '#4c6b55', 'Seitenturm', 'Schießt von den Seitentürmen', 'Leichte Rüstung, Umhang in Teamfarbe und Langbogen.', 'Stürzt mit dem Turm.')]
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
<meta name="claude:search" content="Entwurfsblätter für die 15 Figuren des Strategiespiels Kreuzfeuer: jede mit großer Heldenpose, Ansicht von vorn, Seite und Rücken, Aktions- und Todespose, Farbpalette und kurzer Beschreibung. Realistisch gestaltete 3D-Fantasyfiguren auf gedeckten Farbfeldern. Auch: Charakterbogen, character sheet, model sheet, Konzeptkunst.">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Lilita+One&family=Nunito:wght@500;800&display=swap"><style>
:root{{color-scheme:dark}}*{{box-sizing:border-box;min-width:0}}html{{scroll-behavior:smooth}}body{{margin:0;background:#17203a;color:#fff;font:500 17px/1.55 Nunito,system-ui,sans-serif;overflow-x:clip}}img{{max-width:100%;height:auto;display:block}}
header{{overflow:hidden;background:linear-gradient(#3f8fdc,#7cc3ee 62%,#8fbf4d 62.2%,#6da03a);padding:clamp(24px,4vw,52px) 0 0;text-align:center}}h1,h2{{font-family:"Lilita One",Nunito,sans-serif;font-weight:400;line-height:1.05;margin:0;text-shadow:0 3px 0 #17203a}}h1{{font-size:clamp(34px,6vw,52px)}}header p{{max-width:56ch;margin:12px auto 0;padding:0 16px;color:#0f1a33;font-weight:800}}header img{{width:min(1500px,118vw);max-width:none;margin:-3vw 50% 0;transform:translateX(-50%)}}
nav{{display:flex;gap:8px;overflow-x:auto;padding:12px 16px;background:#17203a;scrollbar-width:none}}nav a{{flex:none;color:#fff;text-decoration:none;font-weight:800;padding:10px 14px;border-radius:12px;background:#2a3761}}nav a:focus-visible{{outline:3px solid #ffd23d}}
section{{background:var(--f);background:linear-gradient(165deg,var(--f),color-mix(in srgb,var(--f) 62%,#17203a))}}.in{{max-width:1240px;margin:auto;padding:clamp(24px,4vw,56px) max(16px,4vw);display:grid;grid-template-columns:minmax(0,1.05fr) minmax(0,1fr);gap:8px clamp(20px,4vw,56px);align-items:center}}section:nth-of-type(even) .held{{order:2}}h2{{font-size:clamp(34px,5vw,50px)}}.tx p{{max-width:46ch;margin:12px 0 0}}.ro{{font-weight:800}}.ro b{{background:#17203a;border-radius:9px;padding:3px 10px;margin-right:6px}}
.pal{{display:flex;margin-top:20px;border:3px solid #17203a;border-radius:14px;overflow:hidden;max-width:420px}}.pal i{{flex:1;height:44px}}.pics{{order:3;grid-column:1/-1;display:grid;grid-template-columns:repeat(6,minmax(0,1fr));gap:10px}}figure{{margin:0;background:#17203a33;border-radius:16px;padding:6px 6px 10px;text-align:center;font-weight:800;font-size:15px}}
footer{{max-width:1240px;margin:auto;padding:32px max(16px,4vw) 56px}}@media(max-width:640px){{.in{{grid-template-columns:minmax(0,1fr)}}section:nth-of-type(even) .held{{order:0}}.held{{margin:-14px auto;width:88%}}.pics{{grid-template-columns:repeat(3,minmax(0,1fr))}}}}@media(prefers-reduced-motion:reduce){{html{{scroll-behavior:auto}}}}
</style></head><body><header><h1>Kreuzfeuer: die Truppe</h1><p>15 Figuren, gezeigt mit den 3D-Modellen aus dem Spiel. Blau und Rot sind Teamfarben und wechseln je nach Spieler.</p><img src="img/gruppe.webp" width="1800" height="900" alt="Alle Truppen nebeneinander"></header><nav aria-label="Figuren">{''.join(f'<a href="#{c[0]}">{c[1]}</a>' for c in C)}</nav>
<main>{''.join(blatt(i, c) for i, c in enumerate(C))}</main><footer>Körper und Gesichter der Menschen beruhen auf MakeHuman (CC0), ihre Bewegungen auf KayKit (CC0). Rüstungen, Waffen, Bestien und Maschinen sind eigens für das Spiel gebaut.</footer></body></html>'''
open(f'{W}/index.html', 'w').write(html); print(len(html) // 1024, 'KB')
