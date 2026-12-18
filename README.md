# Content Licensing Request Management

Lumina Media Networks uses this Salesforce app to check distribution rights, approve offers and track signed agreements.

Open **Content Licensing** in the Salesforce App Launcher and select **Licensing Desk**. The desk shows up to 100 recently modified requests visible to the current user. Open the record number to inspect the full deal. Use the object tabs for older records.

## Walk through a deal

1. In Rights Windows, choose a title, market and channel. Check its dates and whether the distributor allows exclusive rights.
2. Create a draft for a demo Account. The quote uses 30-day periods, rounding up. An exclusive grant costs twice the base rate. All offers go to pricing review.
3. Choose **Check rights**, then **Submit**. A pricing queue member uses **Review** and gives a reason. A rejected offer can be revised. Withdrawal is available on a draft.
4. After approval, choose **Sign** and enter a unique reference and signature date. Salesforce records the external signature. It does not collect electronic signatures.
5. Confirm the agreement in License Agreements. The expiry batch checks signed requests daily at 02:00 in the scheduling user's time zone. The renewal job creates one task within the configured notice period.
6. Open **Lumina Reports** or **Lumina Dashboards** to review the pipeline and renewals.

## Implementation

- The stage and fee history belongs to the request. A signed agreement snapshots the negotiated fee. Catalogue list prices are live estimates.
- Rights checks use the title, territory, channel and inclusive dates. They run again on signature, including conflicts on other source windows. The private request model keeps other clients' details out of the error.
- An administrator can adjust the review and notice periods on the Default Lumina Policy record. Pause Reminders in Lumina Settings affects renewal tasks only.
- The Coordinator manages requests. Rights manages the catalogue. Pricing reviews requests in the queue. Users with no Account access see a restricted client label.
- The platform event Lumina_Issued__e publishes the agreement ID after commit. An authenticated integration with class and record access can check a specific release with GET /services/apexrest/lumina/delivery/{agreementId}?title=LM-D02&territory=India&channel=Streaming. No external distribution service is connected.

## Fresh Developer Edition setup

Use Salesforce CLI and a separate authorized alias. Review existing metadata names, available licenses, approval queues and organization settings before deployment. Deploy the matching rule before its duplicate rule. Run the scripts only in a development org.

1. Run sf project deploy start --manifest manifest/core.xml --target-org YOUR_ALIAS --wait 15. After the matching rule activates, run sf project deploy start --source-dir force-app/main/default/duplicateRules --target-org YOUR_ALIAS --wait 15.
2. Run scripts/admin.apex as the development administrator. scripts/users.apex creates three dedicated test users and consumes one Salesforce and two Platform licenses. The scripts use the standard English profile names.
3. Run scripts/catalogue.apex followed by scripts/deals.apex and scripts/route.apex to create the fictional pipeline and route demo work.
4. Run sf apex run test --class-names LuminaTest --code-coverage --result-format human --wait 15 --target-org YOUR_ALIAS.
5. Run scripts/schedule.apex once after deploying Apex, then scripts/check.apex to inspect the result. To run each script use sf apex run --target-org YOUR_ALIAS --file scripts/NAME.apex.

Salesforce can block changes to a class with a pending scheduled job. For incremental releases deploy only changed files. Keep org credentials, session links and local CLI state out of Git.
