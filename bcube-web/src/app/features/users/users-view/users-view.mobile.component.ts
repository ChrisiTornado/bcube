import { Component, ChangeDetectionStrategy } from '@angular/core';
import { TableModule } from 'primeng/table';
import { ButtonModule } from 'primeng/button';
import { UpdateUserComponent } from '@features/users/users-view/update-user/update-user.component';
import { DeleteUserComponent } from '@features/users/users-view/delete-user/delete-user.component';
import { LoadingSpinnerComponent } from '@shared/ui/loading-spinner/loading-spinner.component';
import { CommonModule } from '@angular/common';
import { PagerComponent } from '@shared/ui/pager/pager.component';
import { RouterLink } from '@angular/router';
import { UsersViewComponent } from './users-view.component';

/**
 * The user list on a phone: a card per user with the actions underneath instead of a wide table. Loading, paging, editing and deleting are the desktop view's.
 */
@Component({
    selector: 'app-users-view-mobile',
    imports: [PagerComponent, RouterLink, 
        CommonModule,
        LoadingSpinnerComponent,
        TableModule,
        ButtonModule,
        UpdateUserComponent,
        DeleteUserComponent
    ],
    templateUrl: './users-view.mobile.component.html',
    changeDetection: ChangeDetectionStrategy.Eager,
  styleUrls: ['./users-view.component.css', './users-view.mobile.component.css']
})
export class UsersViewMobileComponent extends UsersViewComponent {}
