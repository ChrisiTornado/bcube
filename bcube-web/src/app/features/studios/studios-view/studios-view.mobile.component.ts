import { ChangeDetectionStrategy, Component, signal } from '@angular/core';
import { ButtonModule } from 'primeng/button';
import { LoadingSpinnerComponent } from '@shared/ui/loading-spinner/loading-spinner.component';
import { CreateStudioComponent } from '@features/studios/create-studio/create-studio.component';
import { UpdateStudioComponent } from '@features/studios/studios-view/update-studio/update-studio.component';
import { DeleteStudioComponent } from '@features/studios/studios-view/delete-studio/delete-studio.component';
import { StudioMapComponent } from '@features/studios/studios-view/studio-map/studio-map.component';
import { SwipeGalleryComponent } from '@shared/ui/swipe-gallery/swipe-gallery.component';
import { StudiosViewComponent } from './studios-view.component';

/** Which tab was open last, so "Cubes" in the tab bar comes back to it. */
const MODE_KEY = 'bcube.studios.mode';

function rememberedMode(): 'list' | 'map' {
  try {
    return localStorage.getItem(MODE_KEY) === 'map' ? 'map' : 'list';
  } catch {
    return 'list';
  }
}

/**
 * The cubes on a phone: one column of cards (swipe through the photos) and the map as the second
 * tab, instead of list and map side by side. Loading, paging, selection and navigation are the
 * desktop view's.
 */
@Component({
  selector: 'app-studios-view-mobile',
  imports: [
    ButtonModule,
    LoadingSpinnerComponent,
    CreateStudioComponent,
    UpdateStudioComponent,
    DeleteStudioComponent,
    StudioMapComponent,
    SwipeGalleryComponent
  ],
  templateUrl: './studios-view.mobile.component.html',
  styleUrl: './studios-view.mobile.component.css',
  changeDetection: ChangeDetectionStrategy.Eager
})
export class StudiosViewMobileComponent extends StudiosViewComponent {
  readonly mode = signal<'list' | 'map'>(rememberedMode());

  showMode(mode: 'list' | 'map'): void {
    this.mode.set(mode);
    try {
      localStorage.setItem(MODE_KEY, mode);
    } catch {
      // storage blocked (private mode): the tab just is not remembered
    }
    if (mode === 'map') {
      // The map was laid out while hidden: let it measure itself again.
      setTimeout(() => this.studioMap?.resize());
    }
  }
}
