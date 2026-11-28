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
    { title: 'Hohe Kosten', value: '€60-100', text: 'pro Stunde in Studios' },
    { title: 'Begrenzt', value: '55%', text: 'Kämpfen mit Planungsproblemen' },
    { title: 'Keine Ausrüstung', value: '60%', text: 'haben keinen Zugang zu Equipment' }
  ];

  readonly solutions = [
    { icon: 'pi pi-clock', title: '24/7 Verfügbar', text: 'Online-Buchung per App, automatischer Zugang, keine Wartezeiten' },
    { icon: 'pi pi-euro', title: 'Radikal Günstig', text: '€20/h Standard, €10/h Student-Rate durch Werbefinanzierung' },
    { icon: 'pi pi-microphone', title: 'Professionelles Equipment', text: '€100.000 Hardware: Flea 47n, Neumann U87Ai, DAD Interfaces' }
  ];

  readonly partners: Partner[] = [
    { name: 'Holzbau Willinger', url: 'https://www.holzbau-willinger.at/', logo: 'Willinger_Logo-1.png' },
    { name: 'FH St. Pölten', url: 'https://www.fhstp.ac.at/', logo: 'st.poelten-logo.png' },
    { name: 'Gewista', url: 'https://www.gewista.at/', logo: 'Gewista_Logo_glatt_RGB.png' },
    { name: 'Stadt St. Pölten', url: 'https://www.st-poelten.at/' },
    { name: 'Stadt Wien', url: 'https://www.wien.gv.at/', logo: 'Wien_logo.png' },
    { name: 'Wiener Linien', url: 'https://www.wienerlinien.at/', logo: 'Wiener_Linien_logo.svg.webp' },
    { name: 'Eurovision Song Contest', url: 'https://eurovision.tv/', logo: 'Eurovision_Song_Contest_2015-2025_logo.png' },
    { name: 'Nuki', url: 'https://nuki.io/', logo: 'nuki.png' }
  ];

  scrollTo(section: HTMLElement): void {
    section.scrollIntoView({ behavior: 'smooth' });
  }
}
