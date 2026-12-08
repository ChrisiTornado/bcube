import { ChangeDetectionStrategy, Component } from '@angular/core';
import { RouterLink } from '@angular/router';

interface Partner {
  name: string;
  url: string;
  /** Without a logo file the name is shown as text instead. */
  logo?: string;
}

/** Public info page: the guest start page at "/" and reachable for everyone at "/about". */
@Component({
  selector: 'app-landing',
  imports: [RouterLink],
  changeDetection: ChangeDetectionStrategy.OnPush,
  templateUrl: './landing.component.html',
  styleUrl: './landing.component.css'
})
export class LandingComponent {
  readonly contactEmail = 'office@bcube.at';

  readonly problems = [
    { title: $localize`Hohe Kosten`, value: '€60-100', text: $localize`pro Stunde in Studios` },
    { title: $localize`Begrenzt`, value: '55%', text: $localize`Kämpfen mit Planungsproblemen` },
    { title: $localize`Keine Ausrüstung`, value: '60%', text: $localize`haben keinen Zugang zu Equipment` }
  ];

  readonly solutions = [
    { icon: 'pi pi-clock', title: $localize`24/7 Verfügbar`, text: $localize`Online-Buchung per App, automatischer Zugang, keine Wartezeiten` },
    { icon: 'pi pi-euro', title: $localize`Radikal Günstig`, text: $localize`€20/h Standard, €10/h Student-Rate durch Werbefinanzierung` },
    { icon: 'pi pi-microphone', title: $localize`Professionelles Equipment`, text: $localize`€100.000 Hardware: Flea 47n, Neumann U87Ai, DAD Interfaces` }
  ];

  readonly partners: Partner[] = [
    { name: 'Holzbau Willinger', url: 'https://www.holzbau-willinger.at/', logo: 'Willinger_Logo-1.png' },
    { name: $localize`FH St. Pölten`, url: 'https://www.fhstp.ac.at/', logo: 'st.poelten-logo.png' },
    { name: 'Gewista', url: 'https://www.gewista.at/', logo: 'Gewista_Logo_glatt_RGB.png' },
    { name: $localize`Stadt St. Pölten`, url: 'https://www.st-poelten.at/' },
    { name: $localize`Stadt Wien`, url: 'https://www.wien.gv.at/', logo: 'Wien_logo.png' },
    { name: 'Wiener Linien', url: 'https://www.wienerlinien.at/', logo: 'Wiener_Linien_logo.svg.webp' },
    { name: 'Eurovision Song Contest', url: 'https://eurovision.tv/', logo: 'Eurovision_Song_Contest_2015-2025_logo.png' },
    { name: 'Nuki', url: 'https://nuki.io/', logo: 'nuki.png' }
  ];

  scrollTo(section: HTMLElement): void {
    section.scrollIntoView({ behavior: 'smooth' });
  }
}
