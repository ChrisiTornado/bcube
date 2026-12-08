import { inject } from '@angular/core';
import { Router, Routes } from '@angular/router';
import { authGuard } from '@core/guards/auth.guard';
import { roleGuard } from '@core/guards/role.guard';
import { profileCompleteGuard } from '@core/guards/profile-complete.guard';
import { guestOrUserGuard } from '@core/guards/guest-or-user.guard';
import { landingGuard } from '@core/guards/landing.guard';

export const routes: Routes = [
    {
        path: 'login',
        loadComponent: () => import('@features/auth/login/login.component').then(m => m.LoginComponent)
    },
    {
        path: 'register',
        loadComponent: () => import('@features/auth/register/register.component').then(m => m.RegisterComponent)
    },
    {
        path: 'legal',
        loadComponent: () => import('@features/legal/legal.component').then(m => m.LegalComponent)
    },

    {
        path: 'auth',
        children: [
            {
                path: 'change-password',
                loadComponent: () => import('@features/auth/change-password/change-password.component').then(m => m.ChangePasswordComponent)
            },
            {
                path: 'email-reset',
                loadComponent: () => import('@features/auth/email-reset/email-reset.component').then(m => m.EmailResetComponent)
            },
            {
                path: 'enter-code',
                loadComponent: () => import('@features/auth/enter-code/enter-code.component').then(m => m.EnterCodeComponent)
            },
            {
                path: 'oauth-callback',
                loadComponent: () => import('@features/auth/oauth-callback/oauth-callback.component').then(m => m.OauthCallbackComponent)
            },
            {
                path: 'verify-email',
                loadComponent: () => import('@features/auth/verify-email/verify-email.component').then(m => m.VerifyEmailComponent)
            },
            {
                path: 'complete-profile',
                loadComponent: () => import('@features/auth/complete-profile-page/complete-profile-page.component').then(m => m.CompleteProfilePageComponent)
            },
        ]
    },

    {
        path: 'admin-dashboard',
        loadComponent: () => import('@app/layout/admin-shell/admin-shell.component').then(m => m.AdminShellComponent),
        canActivate: [authGuard, profileCompleteGuard, roleGuard],
        data: { expectedRole: 'ADMIN' },
        children: [
            { path: '', redirectTo: 'studios', pathMatch: 'full' },
            {
                path: 'studios',
                loadComponent: () => import('@features/studios/studios-view/studios-view.component').then(m => m.StudiosViewComponent)
            },
            {
                path: 'users',
                loadComponent: () => import('@features/users/users-view/users-view.component').then(m => m.UsersViewComponent)
            },
            {
                path: 'bookings',
                loadComponent: () => import('@features/bookings/bookings-view/bookings-view.component').then(m => m.BookingsViewComponent)
            },
            {
                path: 'calendar',
                loadComponent: () => import('@features/bookings/calendar-view/calendar-view.component').then(m => m.CalendarViewComponent)
            },
            {
                path: 'profile',
                loadComponent: () => import('@features/profile/profile-view/profile-view.component').then(m => m.ProfileViewComponent)
            },
            {
                path: 'profile/personal',
                data: { section: 'personal' },
                loadComponent: () => import('@features/profile/profile-edit/profile-edit.component').then(m => m.ProfileEditComponent)
            },
            {
                path: 'profile/address',
                data: { section: 'address' },
                loadComponent: () => import('@features/profile/profile-edit/profile-edit.component').then(m => m.ProfileEditComponent)
            },
            {
                path: 'profile/notifications',
                loadComponent: () => import('@features/profile/notification-settings/notification-settings.component').then(m => m.NotificationSettingsComponent)
            },
            {
                path: 'studio-details/:id',
                loadComponent: () => import('@features/studios/studios-view/studio-details/studio-details.component').then(m => m.StudioDetailsComponent)
            },
            {
                path: 'booking-details/:id',
                loadComponent: () => import('@features/bookings/bookings-view/booking-details/booking-details.component').then(m => m.BookingDetailsComponent)
            },
            {
                // A customer's payments (from the users list), like the app's admin user details.
                path: 'users/:userId/payments',
                loadComponent: () => import('@features/payments/payment-history-view/payment-history-view.component').then(m => m.PaymentHistoryViewComponent)
            },
            {
                path: 'vouchers',
                loadComponent: () => import('@features/vouchers/vouchers-view/vouchers-view.component').then(m => m.VouchersViewComponent)
            },
            {
                // Problems reported at check-in/out; the admin mail links to the details.
                path: 'incidents',
                loadComponent: () => import('@features/incidents/incidents-view/incidents-view.component').then(m => m.IncidentsViewComponent)
            },
            {
                path: 'incidents/:id',
                loadComponent: () => import('@features/incidents/incident-details/incident-details.component').then(m => m.IncidentDetailsComponent)
            },
            {
                // Nuki locks: state, battery, codes, and which cube uses each.
                path: 'locks',
                loadComponent: () => import('@features/admin/locks-view/locks-view.component').then(m => m.LocksViewComponent)
            },
            {
                // What admins changed, from every service.
                path: 'audit',
                loadComponent: () => import('@features/admin/audit-view/audit-view.component').then(m => m.AuditViewComponent)
            }
        ]
    },
    // Legacy prefix from before the user area moved to the app root - keeps old bookmarks and
    // already-sent e-mail links working: /user-dashboard/studio-details/4 -> /studio-details/4.
    {
        path: 'user-dashboard',
        children: [{
            path: '**',
            redirectTo: ({ url, queryParams, fragment }) =>
                inject(Router).createUrlTree(url.map(segment => segment.path), { queryParams, fragment: fragment ?? undefined })
        }]
    },

    // User area at the app root, which is also the public landing page: guests can browse cubes,
    // studio details and the calendar tab (which then prompt them to sign in); everything tied
    // to a personal account keeps authGuard. Must stay after every other top-level path.
    {
        path: '',
        loadComponent: () => import('@app/layout/user-shell/user-shell.component').then(m => m.UserShellComponent),
        canActivate: [guestOrUserGuard],
        children: [
            {
                path: '',
                pathMatch: 'full',
                canActivate: [landingGuard],
                loadComponent: () => import('@features/landing/landing.component').then(m => m.LandingComponent)
            },
            {
                path: 'about',
                loadComponent: () => import('@features/landing/landing.component').then(m => m.LandingComponent)
            },
            {
                path: 'studios',
                loadComponent: () => import('@features/studios/studios-view/studios-view.component').then(m => m.StudiosViewComponent)
            },
            {
                path: 'my-cube',
                loadComponent: () => import('@features/studios/my-cube-view/my-cube-view.component').then(m => m.MyCubeViewComponent)
            },
            {
                path: 'calendar',
                loadComponent: () => import('@features/bookings/calendar-view/calendar-view.component').then(m => m.CalendarViewComponent)
            },
            {
                path: 'bookings',
                canActivate: [authGuard],
                loadComponent: () => import('@features/bookings/bookings-view/bookings-view.component').then(m => m.BookingsViewComponent)
            },
            {
                path: 'profile',
                canActivate: [authGuard],
                loadComponent: () => import('@features/profile/profile-view/profile-view.component').then(m => m.ProfileViewComponent)
            },
            {
                path: 'profile/personal',
                canActivate: [authGuard],
                data: { section: 'personal' },
                loadComponent: () => import('@features/profile/profile-edit/profile-edit.component').then(m => m.ProfileEditComponent)
            },
            {
                path: 'profile/address',
                canActivate: [authGuard],
                data: { section: 'address' },
                loadComponent: () => import('@features/profile/profile-edit/profile-edit.component').then(m => m.ProfileEditComponent)
            },
            {
                path: 'profile/notifications',
                canActivate: [authGuard],
                loadComponent: () => import('@features/profile/notification-settings/notification-settings.component').then(m => m.NotificationSettingsComponent)
            },
            {
                path: 'studio-details/:id',
                loadComponent: () => import('@features/studios/studios-view/studio-details/studio-details.component').then(m => m.StudioDetailsComponent)
            },
            {
                path: 'booking-details/:id',
                canActivate: [authGuard],
                loadComponent: () => import('@features/bookings/bookings-view/booking-details/booking-details.component').then(m => m.BookingDetailsComponent)
            }
        ]
    },

    { path: '**', redirectTo: 'studios' }
];
