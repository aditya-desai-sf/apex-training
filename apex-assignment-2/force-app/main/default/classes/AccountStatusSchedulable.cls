public with sharing class AccountStatusSchedulable implements Schedulable {
    
    public void execute(SchedulableContext sc) {
        Database.executeBatch(new AccountStatusBatchable(), 200);
    }
}