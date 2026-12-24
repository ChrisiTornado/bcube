import { inject } from '@angular/core';
import { Router, Routes } from '@angular/router';
import { authGuard } from '@core/guards/auth.guard';
import { roleGuard } from '@core/guards/role.guard';
import { profileCompleteGuard } from '@core/guards/profile-complete.guard';
import { guestOrUserGuard } from '@core/guards/guest-or-user.guard';
import { landingGuard } from '@core/guards/landing.guard';
import { responsiveRoute } from '@core/viewport/responsive-route';

export const routes: Routes = [
    {
        path: 'login',
        ...responsiveRoute({
                desktop: () => import('@features/auth/login/login.component').then(m => m.LoginComponent),
                mobile: () => import('@features/auth/login/login.mobile.component').then(m => m.LoginMobileComponent)
            })
    },
    {
        path: 'register',
        ...responsiveRoute({
                desktop: () => import('@features/auth/register/register.component').then(m => m.RegisterComponent),
                mobile: () => import('@features/auth/register/register.mobile.component').then(m => m.RegisterMobileComponent)
            })
    },
    {
        path: 'legal',
        ...responsiveRoute({
                desktop: () => import('@features/legal/legal.component').then(m => m.LegalComponent),
                mobile: () => import('@features/legal/legal.mobile.component').then(m => m.LegalMobileComponent)
            })
    },

    {
        path: 'auth',
        children: [
            {
                path: 'change-password',
                ...responsiveRoute({
                desktop: () => import('@features/auth/change-password/change-password.component').then(m => m.ChangePasswordComponent),
                mobile: () => import('@features/auth/change-password/change-password.mobile.component').then(m => m.ChangePasswordMobileComponent)
            })
            },
            {
                path: 'email-reset',
                ...responsiveRoute({
                desktop: () => import('@features/auth/email-reset/email-reset.component').then(m => m.EmailResetComponent),
                mobile: () => import('@features/auth/email-reset/email-reset.mobile.component').then(m => m.EmailResetMobileComponent)
            })
            },
            {
                path: 'enter-code',
                ...responsiveRoute({
                desktop: () => import('@features/auth/enter-code/enter-code.component').then(m => m.EnterCodeComponent),
                mobile: () => import('@features/auth/enter-code/enter-code.mobile.component').then(m => m.EnterCodeMobileComponent)
            })
            },
            {
                path: 'oauth-callback',
                ...responsiveRoute({
                    desktop: () => import('@features/auth/oauth-callback/oauth-callback.component').then(m => m.OauthCallbackComponent),
                    mobile: () => import('@features/auth/oauth-callback/oauth-callback.mobile.component').then(m => m.OauthCallbackMobileComponent)
                })
            },
            {
                path: 'verify-email',
                ...responsiveRoute({
                desktop: () => import('@features/auth/verify-email/verify-email.component').then(m => m.VerifyEmailComponent),
                mobile: () => import('@features/auth/verify-email/verify-email.mobile.component').then(m => m.VerifyEmailMobileComponent)
            })
            },
            {
                path: 'complete-profile',
                ...responsiveRoute({
                desktop: () => import('@features/auth/complete-profile-page/complete-profile-page.component').then(m => m.CompleteProfilePageComponent),
                mobile: () => import('@features/auth/complete-profile-page/complete-profile-page.mobile.component').then(m => m.CompleteProfilePageMobileComponent)
            })
            },
        ]
    },

    {
        path: 'admin-dashboard',
        ...responsiveRoute({
            desktop: () => import('@app/layout/admin-shell/admin-shell.component').then(m => m.AdminShellComponent),
            mobile: () => import('@app/layout/admin-shell/admin-shell.mobile.component').then(m => m.AdminShellMobileComponent)
        }, { expectedRole: 'ADMIN' }),
        canActivate: [authGuard, profileCompleteGuard, roleGuard],
        children: [
            { path: '', redirectTo: 'studios', pathMatch: 'full' },
            {
                path: 'studios',
                ...responsiveRoute({
                desktop: () => import('@features/studios/studios-view/studios-view.component').then(m => m.StudiosViewComponent),
                mobile: () => import('@features/studios/studios-view/studios-view.mobile.component').then(m => m.StudiosViewMobileComponent)
            })
            },
            {
                path: 'users',
                ...responsiveRoute({
                desktop: () => import('@features/users/users-view/users-view.component').then(m => m.UsersViewComponent),
                mobile: () => import('@features/users/users-view/users-view.mobile.component').then(m => m.UsersViewMobileComponent)
            })
            },
            {
                path: 'bookings',
                ...responsiveRoute({
                desktop: () => import('@features/bookings/bookings-view/bookings-view.component').then(m => m.BookingsViewComponent),
                mobile: () => import('@features/bookings/bookings-view/bookings-view.mobile.component').then(m => m.BookingsViewMobileComponent)
            })
            },
            {
                path: 'calendar',
                ...responsiveRoute({
                desktop: () => import('@features/bookings/calendar-view/calendar-view.component').then(m => m.CalendarViewComponent),
                mobile: () => import('@features/bookings/calendar-view/calendar-view.mobile.component').then(m => m.CalendarViewMobileComponent)
            })
            },
            {
                path: 'profile',
                ...responsiveRoute({
                desktop: () => import('@features/profile/profile-view/profile-view.component').then(m => m.ProfileViewComponent),
                mobile: () => import('@features/profile/profile-view/profile-view.mobile.component').then(m => m.ProfileViewMobileComponent)
            })
            },
            {
                path: 'profile/personal',
                ...responsiveRoute({
                    desktop: () => import('@features/profile/profile-edit/profile-edit.component').then(m => m.ProfileEditComponent),
                    mobile: () => import('@features/profile/profile-edit/profile-edit.mobile.component').then(m => m.ProfileEditMobileComponent)
                }, { section: 'personal' })
            },
            {
                path: 'profile/address',
                ...responsiveRoute({
                    desktop: () => import('@features/profile/profile-edit/profile-edit.component').then(m => m.ProfileEditComponent),
                    mobile: () => import('@features/profile/profile-edit/profile-edit.mobile.component').then(m => m.ProfileEditMobileComponent)
                }, { section: 'address' })
            },
            {
                path: 'profile/notifications',
                ...responsiveRoute({
                desktop: () => import('@features/profile/notification-settings/notification-settings.component').then(m => m.NotificationSettingsComponent),
                mobile: () => import('@features/profile/notification-settings/notification-settings.mobile.component').then(m => m.NotificationSettingsMobileComponent)
            })
            },
            {
                path: 'studio-details/:id',
                ...responsiveRoute({
                desktop: () => import('@features/studios/studios-view/studio-details/studio-details.component').then(m => m.StudioDetailsComponent),
                mobile: () => import('@features/studios/studios-view/studio-details/studio-details.mobile.component').then(m => m.StudioDetailsMobileComponent)
            })
            },
            {
                path: 'booking-details/:id',
                ...responsiveRoute({
                desktop: () => import('@features/bookings/bookings-view/booking-details/booking-details.component').then(m => m.BookingDetailsComponent),
                mobile: () => import('@features/bookings/bookings-view/booking-details/booking-details.mobile.component').then(m => m.BookingDetailsMobileComponent)
            })
            },
            {
                // A customer's payments (from the users list), like the app's admin user details.
                path: 'users/:userId',
                loadComponent: () => import('@features/users/user-details/user-details.component').then(m => m.UserDetailsComponent)
            },
            {
                path: 'users/:userId/payments',
                ...responsiveRoute({
                desktop: () => import('@features/payments/payment-history-view/payment-history-view.component').then(m => m.PaymentHistoryViewComponent),
                mobile: () => import('@features/payments/payment-history-view/payment-history-view.mobile.component').then(m => m.PaymentHistoryViewMobileComponent)
            })
            },
            {
                path: 'vouchers',
                ...responsiveRoute({
                desktop: () => import('@features/vouchers/vouchers-view/vouchers-view.component').then(m => m.VouchersViewComponent),
                mobile: () => import('@features/vouchers/vouchers-view/vouchers-view.mobile.component').then(m => m.VouchersViewMobileComponent)
            })
            },
            {
                // Problems reported at check-in/out; the admin mail links to the details.
                path: 'incidents',
                ...responsiveRoute({
                desktop: () => import('@features/incidents/incidents-view/incidents-view.component').then(m => m.IncidentsViewComponent),
                mobile: () => import('@features/incidents/incidents-view/incidents-view.mobile.component').then(m => m.IncidentsViewMobileComponent)
            })
            },
            {
                path: 'incidents/:id',
                ...responsiveRoute({
                desktop: () => import('@features/incidents/incident-details/incident-details.component').then(m => m.IncidentDetailsComponent),
                mobile: () => import('@features/incidents/incident-details/incident-details.mobile.component').then(m => m.IncidentDetailsMobileComponent)
            })
            },
            {
                // Nuki locks: state, battery, codes, and which cube uses each.
                path: 'locks',
                ...responsiveRoute({
                desktop: () => import('@features/admin/locks-view/locks-view.component').then(m => m.LocksViewComponent),
                mobile: () => import('@features/admin/locks-view/locks-view.mobile.component').then(m => m.LocksViewMobileComponent)
            })
            },
            {
                // What admins changed, from every service.
                path: 'audit',
                ...responsiveRoute({
                desktop: () => import('@features/admin/audit-view/audit-view.component').then(m => m.AuditViewComponent),
                mobile: () => import('@features/admin/audit-view/audit-view.mobile.component').then(m => m.AuditViewMobileComponent)
            })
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
        ...responsiveRoute({
            desktop: () => import('@app/layout/user-shell/user-shell.component').then(m => m.UserShellComponent),
            mobile: () => import('@app/layout/user-shell/user-shell.mobile.component').then(m => m.UserShellMobileComponent)
        }),
        canActivate: [guestOrUserGuard],
        children: [
            {
                path: '',
                pathMatch: 'full',
                canActivate: [landingGuard],
                ...responsiveRoute({
                desktop: () => import('@features/landing/landing.component').then(m => m.LandingComponent),
                mobile: () => import('@features/landing/landing.mobile.component').then(m => m.LandingMobileComponent)
            })
            },
            {
                path: 'about',
                ...responsiveRoute({
                desktop: () => import('@features/landing/landing.component').then(m => m.LandingComponent),
                mobile: () => import('@features/landing/landing.mobile.component').then(m => m.LandingMobileComponent)
            })
            },
            {
                path: 'studios',
                ...responsiveRoute({
                desktop: () => import('@features/studios/studios-view/studios-view.component').then(m => m.StudiosViewComponent),
                mobile: () => import('@features/studios/studios-view/studios-view.mobile.component').then(m => m.StudiosViewMobileComponent)
            })
            },
            {
                path: 'my-cube',
                ...responsiveRoute({
                desktop: () => import('@features/studios/my-cube-view/my-cube-view.component').then(m => m.MyCubeViewComponent),
                mobile: () => import('@features/studios/my-cube-view/my-cube-view.mobile.component').then(m => m.MyCubeViewMobileComponent)
            })
            },
            {
                path: 'calendar',
                ...responsiveRoute({
                desktop: () => import('@features/bookings/calendar-view/calendar-view.component').then(m => m.CalendarViewComponent),
                mobile: () => import('@features/bookings/calendar-view/calendar-view.mobile.component').then(m => m.CalendarViewMobileComponent)
            })
            },
            {
                path: 'bookings',
                canActivate: [authGuard],
                ...responsiveRoute({
                desktop: () => import('@features/bookings/bookings-view/bookings-view.component').then(m => m.BookingsViewComponent),
                mobile: () => import('@features/bookings/bookings-view/bookings-view.mobile.component').then(m => m.BookingsViewMobileComponent)
            })
            },
            {
                path: 'profile',
                canActivate: [authGuard],
                ...responsiveRoute({
                desktop: () => import('@features/profile/profile-view/profile-view.component').then(m => m.ProfileViewComponent),
                mobile: () => import('@features/profile/profile-view/profile-view.mobile.component').then(m => m.ProfileViewMobileComponent)
            })
            },
            {
                path: 'profile/personal',
                canActivate: [authGuard],
                ...responsiveRoute({
                    desktop: () => import('@features/profile/profile-edit/profile-edit.component').then(m => m.ProfileEditComponent),
                    mobile: () => import('@features/profile/profile-edit/profile-edit.mobile.component').then(m => m.ProfileEditMobileComponent)
                }, { section: 'personal' })
            },
            {
                path: 'profile/address',
                canActivate: [authGuard],
                ...responsiveRoute({
                    desktop: () => import('@features/profile/profile-edit/profile-edit.component').then(m => m.ProfileEditComponent),
                    mobile: () => import('@features/profile/profile-edit/profile-edit.mobile.component').then(m => m.ProfileEditMobileComponent)
                }, { section: 'address' })
            },
            {
                path: 'profile/notifications',
                canActivate: [authGuard],
                ...responsiveRoute({
                desktop: () => import('@features/profile/notification-settings/notification-settings.component').then(m => m.NotificationSettingsComponent),
                mobile: () => import('@features/profile/notification-settings/notification-settings.mobile.component').then(m => m.NotificationSettingsMobileComponent)
            })
            },
            {
                path: 'studio-details/:id',
                ...responsiveRoute({
                desktop: () => import('@features/studios/studios-view/studio-details/studio-details.component').then(m => m.StudioDetailsComponent),
                mobile: () => import('@features/studios/studios-view/studio-details/studio-details.mobile.component').then(m => m.StudioDetailsMobileComponent)
            })
            },
            {
                // Stripe's payment page sends the customer back here.
                path: 'payment-return',
                canActivate: [authGuard],
                loadComponent: () => import('@features/payments/payment-return/payment-return.component').then(m => m.PaymentReturnComponent)
            },
            {
                path: 'booking-details/:id',
                canActivate: [authGuard],
                ...responsiveRoute({
                desktop: () => import('@features/bookings/bookings-view/booking-details/booking-details.component').then(m => m.BookingDetailsComponent),
                mobile: () => import('@features/bookings/bookings-view/booking-details/booking-details.mobile.component').then(m => m.BookingDetailsMobileComponent)
            })
            }
        ]
    },

    { path: '**', redirectTo: 'studios' }
];
