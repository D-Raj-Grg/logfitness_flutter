# Devices and SMS settings parity (Gym Tross 2.0)

Source of truth: the web console on saas origin/main (073b206). No database changes: everything uses RPCs already granted to `authenticated`.

| Track | Owns | Delivers |
|---|---|---|
| A. Devices | data/devices, features/settings/devices, settings_screen.dart, staff_capabilities.dart | Settings > Devices (register, rename, rotate key, disable, SIM modem, open phone); correct messaging status line |
| B. SIM sending | data/notifications (SIM files), features/settings/notifications/sms | SIM/Gateway route, retries, SIM card with status, limits, balance, test SMS, restarts |
| C. Notification screen | notification_settings_screen.dart, gateway_form, rules_form, notification_settings_actions | Sending / Automatic messages / Wording tabs, web copy, gateway test with SIM |

Rules: device keys shown once, never stored or logged. Actions that stop the door (rotate, disable, SIM on, restart device) always confirm first.
