@IsTest
private class AccountStatusScheduledTest {

    @IsTest
    static void testScheduleExecution() {
        String cronExp = '0 0 0 * * ?';
        String jobName = 'Test Account Status Job';

        System.Test.startTest();
        String jobId = System.schedule(jobName, cronExp, new AccountStatusSchedulable());
        System.Test.stopTest();

        CronTrigger ct = [
            SELECT Id, CronExpression, TimesTriggered, State
            FROM CronTrigger
            WHERE Id = :jobId
        ];
        
        Assert.areEqual(cronExp, ct.CronExpression, 'Cron expression should match.');
        
        List<AsyncApexJob> batchJobs = [
            SELECT Id, Status, ApexClass.Name
            FROM AsyncApexJob
            WHERE JobType = 'BatchApex'
            AND ApexClass.Name = 'AccountStatusBatchable'
        ];
        
        Assert.isFalse(batchJobs.isEmpty(), 'AccountStatusBatchable should have been executed.');
    }
}