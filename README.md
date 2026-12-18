# Content Licensing

A Salesforce app for managing media licensing requests. Staff check rights by territory, channel and date, submit prices for approval, and track signed agreements and renewals.

## Setup

In a Developer Edition org, deploy the core metadata first. Once the matching rule is active, deploy the duplicate rule.

```sh
sf project deploy start -x manifest/core.xml -o YOUR_ALIAS
sf project deploy start -d force-app/main/default/duplicateRules -o YOUR_ALIAS
```

Run `scripts/admin.apex` to give the current admin licensing access and pricing queue membership. Run `scripts/schedule.apex` to schedule daily expiry checks.

For role testing, `scripts/users.apex` creates three test users and uses one Salesforce license and two Platform licenses. To load sample requests, run `catalogue.apex`, `deals.apex` and `route.apex` in that order after creating the test users.

```sh
sf apex run -f scripts/admin.apex -o YOUR_ALIAS
sf apex run test -n LuminaTest -c -r human -w 15 -o YOUR_ALIAS
```

Open **Content Licensing** in the App Launcher and select **Licensing Desk**.
