import { ChangeDetectionStrategy, Component, signal } from '@angular/core';
import { RouterLink } from '@angular/router';
import { PATTERNS } from '@shared/util/validation-patterns';
import { CONTACT } from '@shared/config/contact';

interface Partner {
  name: string;
  url: string;
  /** Without a logo file the name is shown as text instead. */
  logo?: string;
}

interface TeamMember {
  name: string;
  role: string;
  /** In assets/images/team/. Until the file exists, the initials show instead. */
  photo: string;
}

interface SocialLink {
  label: string;
  icon: string;
  url: string;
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
  readonly contactEmail = CONTACT.email;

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

  // The four founders. Two run the company day to day; on the page all four are simply the team.
  readonly team: TeamMember[] = [
    { name: 'Fabien Damböck', role: $localize`Co-Founder · Geschäftsführung`, photo: 'fabien.jpg' },
    { name: 'Maximillian Röxeisen', role: $localize`Co-Founder · Geschäftsführung`, photo: 'maximillian.jpg' },
    { name: 'Christophe Andunda', role: $localize`Co-Founder`, photo: 'christophe.jpg' },
    { name: 'Collins', role: $localize`Co-Founder`, photo: 'collins.jpg' }
  ];

  // Check the handles before going live: links lead to these profiles.
  readonly socials: SocialLink[] = [
    { label: 'Instagram', icon: 'pi pi-instagram', url: 'https://www.instagram.com/bcube.at/' },
    { label: 'TikTok', icon: 'pi pi-tiktok', url: 'https://www.tiktok.com/@bcube.at' },
    { label: 'YouTube', icon: 'pi pi-youtube', url: 'https://www.youtube.com/@bcube_at' },
    { label: 'LinkedIn', icon: 'pi pi-linkedin', url: 'https://www.linkedin.com/company/bcube-at/' }
  ];

  /** Photos that failed to load (not added yet): their initials show. */
  readonly missingPhotos = signal<ReadonlySet<string>>(new Set());

  photoMissing(member: TeamMember): void {
    this.missingPhotos.update(names => new Set(names).add(member.name));
  }

  initials(name: string): string {
    // First and last name: "Fabien Damböck" → "FD".
    const parts = name.trim().split(PATTERNS.whitespace);
    return (parts[0].slice(0, 1) + (parts.length > 1 ? parts[parts.length - 1].slice(0, 1) : '')).toUpperCase();
  }

  scrollTo(section: HTMLElement): void {
    section.scrollIntoView({ behavior: 'smooth' });
  }
}
