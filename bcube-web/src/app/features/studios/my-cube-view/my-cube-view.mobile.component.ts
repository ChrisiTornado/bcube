import { ChangeDetectionStrategy, Component } from '@angular/core';
import { RouterLink } from '@angular/router';
import { ButtonModule } from 'primeng/button';
import { LoadingSpinnerComponent } from '@shared/ui/loading-spinner/loading-spinner.component';
import { ColorSwatchesComponent } from './color-swatches.component';
import { StudioPreviewComponent } from './studio-preview.component';
import { MyCubeViewComponent } from './my-cube-view.component';

/**
 * Mein Cube (light profile) on a phone: preview on top, the controls below, sliders sized for thumbs. Profile handling is the desktop view's; the template is shared.
 */
@Component({
  selector: 'app-my-cube-view-mobile',
  imports: [ButtonModule, RouterLink, ColorSwatchesComponent, StudioPreviewComponent, LoadingSpinnerComponent],
  changeDetection: ChangeDetectionStrategy.OnPush,
  templateUrl: './my-cube-view.component.html',
  styleUrls: ['./my-cube-view.component.css', './my-cube-view.mobile.component.css']
})
export class MyCubeViewMobileComponent extends MyCubeViewComponent {}
