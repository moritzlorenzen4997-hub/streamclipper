// Maße der Welt, passend zu skripte/welt.gd und tools/welt_aussen.py
const float HALB = 1536.0;      // halbe Kantenlänge in Metern
const float ZELLE = 1.5;        // Abstand der Höhenpunkte
const int LETZT = 2048;         // letzter Höhenpunkt
const float KANTE = 3073.5;     // Breite der Maskenbilder: 2049 Punkte zu 1,5 m
float frost(float z) { return smoothstep(-745.0, -830.0, z); }   // Anteil der Frostkrone
float bucht(vec2 p) { return smoothstep(-380.0, -560.0, p.y) * smoothstep(-770.0, -715.0, p.y) * smoothstep(60.0, 150.0, p.x); }
