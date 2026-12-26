public with sharing class AccountStatusBatchable implements Database.Batchable<sObject> {

    public Database.QueryLocator start(Database.BatchableContext bc) {
        Date cutoffDate = Date.today().addDays(-90);
        
        return Database.getQueryLocator([
            SELECT Id, Account_Status__c, LastActivityDate
            FROM Account
            WHERE (Account_Status__c = 'Active' OR Account_Status__c = null)
              AND (LastActivityDate = null OR LastActivityDate < :cutoffDate)
        ]);
    }

    public void execute(Database.BatchableContext bc, List<Account> accountList) {
        for (Account acc : accountList) {
            acc.Account_Status__c = 'Inactive';
        }
        
        if (!accountList.isEmpty()) {
            update accountList;
        }
    }

    public void finish(Database.BatchableContext bc) {
        System.debug('AccountInactivityBatch completed.');
    }
}
