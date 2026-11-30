:- module(knowledge_base, [road/3, city_name/2, city_province/2, city_coords/3]).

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

city_coords(mashhad, 36.2972, 59.6067).
city_coords(chenaran, 36.6381, 59.1184).
city_coords(quchan, 37.1008, 58.5054).
city_coords(neyshabur, 36.2132, 58.7943).
city_coords(sabzevar, 36.2152, 57.6678).
city_coords(torbat_heydarieh, 35.2875, 59.2215).
city_coords(shirvan, 37.3968, 57.9310).
city_coords(bojnurd, 37.4745, 57.3233).
city_coords(esfarayen, 37.0762, 57.5099).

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
