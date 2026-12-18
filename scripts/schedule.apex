if ([SELECT COUNT() FROM CronTrigger WHERE CronJobDetail.Name='Lumina nightly expiry' AND State IN ('WAITING','ACQUIRED','EXECUTING')] == 0)
    System.schedule('Lumina nightly expiry','0 0 2 * * ?',new LuminaExpiry());
Database.executeBatch(new LuminaExpiry(),200);
