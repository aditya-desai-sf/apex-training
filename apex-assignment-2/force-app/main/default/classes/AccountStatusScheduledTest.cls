@IsTest
private class AccountStatusScheduledTest {

    @IsTest
    static void testScheduleExecution() {
        // Use a valid cron expression (e.g., every day at midnight)
        String cronExp = '0 0 0 * * ?';
        String jobName = 'Test Account Status Job';

        System.Test.startTest();
        String jobId = System.schedule(jobName, cronExp, new AccountStatusSchedulable());
        System.Test.stopTest();

        // Verify the scheduled job exists and has the expected cron expression
        CronTrigger ct = [
            SELECT Id, CronExpression, TimesTriggered, State
            FROM CronTrigger
            WHERE Id = :jobId
        ];
        
        Assert.areEqual(cronExp, ct.CronExpression, 'Cron expression should match.');
        
        // Verify that the batch job was enqueued/executed by the scheduler
        List<AsyncApexJob> batchJobs = [
            SELECT Id, Status, ApexClass.Name
            FROM AsyncApexJob
            WHERE JobType = 'BatchApex'
            AND ApexClass.Name = 'AccountStatusBatchable'
        ];
        
        Assert.isFalse(batchJobs.isEmpty(), 'AccountStatusBatchable should have been executed.');
    }
}