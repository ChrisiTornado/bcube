import { ChangeDetectionStrategy, Component } from '@angular/core';
import { FormsModule, ReactiveFormsModule } from '@angular/forms';
import { SelectModule } from 'primeng/select';
import { DialogModule } from 'primeng/dialog';
import { InputTextModule } from 'primeng/inputtext';
import { RouterLink } from '@angular/router';
import { ButtonModule } from 'primeng/button';
import { LoadingSpinnerComponent } from '@shared/ui/loading-spinner/loading-spinner.component';
import { LocksViewComponent } from './locks-view.component';

/**
 * The Nuki locks on a phone: one card per lock, the remote-open form full width. State, warnings and opening are the desktop view's; the template is shared.
 */
@Component({
  selector: 'app-locks-view-mobile',
  imports: [ButtonModule, DialogModule, InputTextModule, SelectModule, FormsModule, ReactiveFormsModule, RouterLink, LoadingSpinnerComponent],
  templateUrl: './locks-view.component.html',
  changeDetection: ChangeDetectionStrategy.Eager,
  styleUrls: ['./locks-view.component.css', './locks-view.mobile.component.css']
})
export class LocksViewMobileComponent extends LocksViewComponent {}
