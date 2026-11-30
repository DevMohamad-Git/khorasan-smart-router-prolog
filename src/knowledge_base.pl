:- module(knowledge_base, [road/3, city_name/2, city_province/2]).

city_name(mashhad, 'Mashhad').
city_name(chenaran, 'Chenaran').
city_name(quchan, 'Quchan').
city_name(neyshabur, 'Neyshabur').
city_name(sabzevar, 'Sabzevar').
city_name(torbat_heydarieh, 'Torbat-e Heydarieh').
city_name(shirvan, 'Shirvan').
city_name(bojnurd, 'Bojnurd').
city_name(esfarayen, 'Esfarayen').

city_province(mashhad, razavi_khorasan).
city_province(chenaran, razavi_khorasan).
city_province(quchan, razavi_khorasan).
city_province(neyshabur, razavi_khorasan).
city_province(sabzevar, razavi_khorasan).
city_province(torbat_heydarieh, razavi_khorasan).
city_province(shirvan, north_khorasan).
city_province(bojnurd, north_khorasan).
city_province(esfarayen, north_khorasan).

road(mashhad, chenaran, 61).
road(chenaran, quchan, 76).
road(quchan, shirvan, 63).
road(shirvan, bojnurd, 63).
road(mashhad, neyshabur, 135).
road(neyshabur, sabzevar, 115).
road(sabzevar, esfarayen, 112).
road(esfarayen, bojnurd, 67).
road(quchan, esfarayen, 194).
road(neyshabur, quchan, 140).
road(mashhad, torbat_heydarieh, 160).
road(neyshabur, torbat_heydarieh, 167).
road(quchan, mashhad, 139).
