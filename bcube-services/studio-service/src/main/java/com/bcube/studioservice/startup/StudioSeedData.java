package com.bcube.studioservice.startup;

import com.bcube.studioservice.persistance.entity.EquipmentCategory;

import java.util.List;

import static com.bcube.studioservice.persistance.entity.EquipmentCategory.HEADPHONES;
import static com.bcube.studioservice.persistance.entity.EquipmentCategory.INSTRUMENT;
import static com.bcube.studioservice.persistance.entity.EquipmentCategory.INTERFACE;
import static com.bcube.studioservice.persistance.entity.EquipmentCategory.MICROPHONE;
import static com.bcube.studioservice.persistance.entity.EquipmentCategory.MONITORING;
import static com.bcube.studioservice.persistance.entity.EquipmentCategory.OTHER;
import static com.bcube.studioservice.persistance.entity.EquipmentCategory.OUTBOARD;
import static com.bcube.studioservice.persistance.entity.EquipmentCategory.ROOM;
import static com.bcube.studioservice.persistance.entity.EquipmentCategory.SOFTWARE;

/**
 * The six demo cubes (each with a made-up lock id, fine while Nuki is in mock mode) {@link StudioInitializer} creates in an empty database. Images are files in
 * {@code resources/logos}; the first one is the cover. All cubes show the same five photos, each in its own order.
 */
final class StudioSeedData {

    record Item(EquipmentCategory category, String name) {
    }

    record Cube(long smartlockId, String name, String description, String street, int plz, double latitude, double longitude,
                int hourlyRateCents, int capacity, int sizeSqm, String houseRules, String accessInstructions,
                List<String> images, List<Item> equipment) {
    }

    static final List<Cube> CUBES = List.of(
            new Cube(17000000001L, "bcube MuseumsQuartier",
                    "Der Producer-Cube mitten im MuseumsQuartier. Ein breiter Arbeitsplatz mit 88 Tasten, nahfeldoptimierte Abhöre und eine ruhige Raumakustik für Beats, Arrangements und Vocals. Zwei Minuten von der U2 entfernt.",
                    "Museumsplatz 1", 1070, 48.2033, 16.3589, 1800, 3, 16,
                    "Keine offenen Getränke am Mischpult. Kopfhörer nach der Session wieder an die Halterung hängen. Ab 22 Uhr bitte beim Verlassen leise sein.",
                    "Der Cube steht im Haupthof links neben dem Eingang zum Leopold Museum. Das Tastenfeld ist rechts neben der Tür.",
                    List.of("new_render_1.jpg", "interior_1.jpeg", "interior_2.jpg", "inside 1.png", "inside 2.png"),
                    List.of(new Item(MICROPHONE, "Neumann TLM 103"), new Item(INTERFACE, "Universal Audio Apollo Twin X"),
                            new Item(MONITORING, "Adam Audio A7V"), new Item(HEADPHONES, "Beyerdynamic DT 770 Pro"),
                            new Item(INSTRUMENT, "Native Instruments Kontrol S88"), new Item(SOFTWARE, "Ableton Live 12 Suite"),
                            new Item(ROOM, "Absorber und Bassfallen"))),
            new Cube(17000000002L, "bcube Burggarten",
                    "Ein warmer Raum zum Schreiben neuer Songs, gleich beim Burggarten. Akustik- und E-Gitarre hängen an der Wand, ein bequemes Sofa lädt zu langen Sessions zu zweit ein. Ideal für Songwriting, Demos und Gesangsproben.",
                    "Goethegasse 1", 1010, 48.2046, 16.3667, 1600, 4, 18,
                    "Instrumente nach dem Spielen zurück in die Halterung. Essen nur am Sofa. Saiten dürfen gewechselt werden, bitte den Müll mitnehmen.",
                    "Eingang über die Goethegasse, der Cube steht direkt hinter dem Parktor. Das Schloss ist links an der Tür.",
                    List.of("interior_1.jpeg", "inside 1.png", "new_render_1.jpg", "inside 2.png", "interior_2.jpg"),
                    List.of(new Item(MICROPHONE, "Shure SM7B"), new Item(MICROPHONE, "Rode NT1"),
                            new Item(INTERFACE, "Focusrite Scarlett 18i8"), new Item(MONITORING, "Yamaha HS7"),
                            new Item(INSTRUMENT, "Fender Player Stratocaster"), new Item(INSTRUMENT, "Yamaha FG830 Westerngitarre"),
                            new Item(OUTBOARD, "Line 6 Helix LT"), new Item(SOFTWARE, "Logic Pro"))),
            new Cube(17000000003L, "bcube Stephansplatz",
                    "Der Podcast-Cube im Herzen der Inneren Stadt. Vier Sprechplätze mit eigenen Mikrofonen und Kopfhörern, dazu ein Mischpult mit Aufnahme auf Knopfdruck. Direkt bei U1 und U3, für Interviews, Hörbücher und Voiceover.",
                    "Stephansplatz 3", 1010, 48.2086, 16.3727, 2000, 4, 15,
                    "Handys auf lautlos. Mikrofonarme vorsichtig bewegen. Aufnahmen auf eigener SD-Karte mitnehmen, lokale Dateien werden täglich gelöscht.",
                    "Der Cube steht an der Nordseite des Platzes neben den Fahrradständern. Code am Tastenfeld rechts eingeben.",
                    List.of("interior_2.jpg", "inside 2.png", "interior_1.jpeg", "new_render_1.jpg", "inside 1.png"),
                    List.of(new Item(MICROPHONE, "4 x Shure MV7"), new Item(INTERFACE, "Rodecaster Pro II"),
                            new Item(HEADPHONES, "4 x Audio-Technica ATH-M40x"), new Item(SOFTWARE, "Hindenburg Pro"),
                            new Item(ROOM, "Akustikschaum an allen Wänden"), new Item(OTHER, "SD-Karten-Leser und USB-C Kabel"))),
            new Cube(17000000004L, "bcube Karlsplatz",
                    "Der Proberaum-Cube bei der TU Wien. E-Drums, Bass- und Gitarrenverstärker stehen bereit, gehört wird über Kopfhörer oder die Abhöre. Gut für Duos und Trios, die ohne Nachbarschaftsärger üben wollen.",
                    "Karlsplatz 13", 1040, 48.1989, 16.3701, 1400, 5, 22,
                    "Drumsticks selbst mitbringen. Verstärker nach der Probe ausschalten. Lautstärke am Verstärker höchstens bis zur Markierung.",
                    "Der Cube steht im Durchgang neben dem Haupteingang der TU. Die Tür geht nach außen auf.",
                    List.of("inside 2.png", "interior_2.jpg", "inside 1.png", "interior_1.jpeg", "new_render_1.jpg"),
                    List.of(new Item(INSTRUMENT, "Roland TD-17KVX E-Drums"), new Item(INSTRUMENT, "Fender Rumble 100 Bassverstärker"),
                            new Item(INSTRUMENT, "Boss Katana 100 Gitarrenverstärker"), new Item(MICROPHONE, "2 x Shure SM58"),
                            new Item(INTERFACE, "Behringer X Air XR18"), new Item(HEADPHONES, "3 x Sennheiser HD 280 Pro"),
                            new Item(OTHER, "Notenständer und Gitarrenkabel"))),
            new Cube(17000000005L, "bcube Studio Hauptbahnhof",
                    "Unser Flaggschiff-Studio direkt am Wiener Hauptbahnhof für Mix und Mastering. Kalibrierte Abhöre mit Subwoofer, analoge Summierung und ein optimierter Sitzplatz. Rund um die Uhr buchbar und bestens öffentlich erreichbar.",
                    "Alfred-Adler-Straße 55", 1100, 48.1851, 16.3795, 2500, 2, 20,
                    "Die Einmessung der Abhöre nicht verstellen. Nach der Session alle Regler am Outboard auf Null. Keine Getränke am Outboard-Rack.",
                    "Der Cube steht am Vorplatz an der Seite Alfred-Adler-Straße, neben den Bäumen. Code am Tastenfeld links der Tür eingeben.",
                    List.of("inside 1.png", "new_render_1.jpg", "inside 2.png", "interior_2.jpg", "interior_1.jpeg"),
                    List.of(new Item(INTERFACE, "RME Fireface UFX III"), new Item(MONITORING, "Genelec 8341A"),
                            new Item(MONITORING, "Genelec 7360A Subwoofer"), new Item(HEADPHONES, "Sennheiser HD 650"),
                            new Item(OUTBOARD, "SSL Fusion"), new Item(SOFTWARE, "Pro Tools Studio"),
                            new Item(SOFTWARE, "FabFilter Mixing Bundle"), new Item(ROOM, "Vermessene Raumakustik mit Diffusoren"))),
            new Cube(17000000006L, "bcube Donauinsel",
                    "Der Content-Cube auf der Donauinsel für Videos, Streams und Social Media. Softboxen, Greenscreen und Kamera sind aufgebaut, das Licht lässt sich frei einstellen. Im Sommer mit dem Rad, das ganze Jahr mit der U1 erreichbar.",
                    "Donauinsel bei der Reichsbrücke", 1220, 48.2293, 16.4109, 1200, 3, 14,
                    "Bitte keinen Sand in den Cube tragen. Greenscreen nicht mit Schuhen betreten. Kameraakku nach der Nutzung an das Ladegerät stecken.",
                    "Von der U1 Station Donauinsel rund drei Minuten flussaufwärts. Das Tastenfeld ist unter dem kleinen Vordach.",
                    List.of("interior_2.jpg", "inside 1.png", "new_render_1.jpg", "interior_1.jpeg", "inside 2.png"),
                    List.of(new Item(MICROPHONE, "Rode Wireless GO II"), new Item(INTERFACE, "Elgato Cam Link 4K"),
                            new Item(HEADPHONES, "Sony MDR-7506"), new Item(SOFTWARE, "OBS Studio"),
                            new Item(OTHER, "Sony ZV-E10 Kamera mit Stativ"), new Item(OTHER, "2 x Softbox und LED-Ringlicht"),
                            new Item(OTHER, "Faltbarer Greenscreen")))
    );

    private StudioSeedData() {
    }
}
