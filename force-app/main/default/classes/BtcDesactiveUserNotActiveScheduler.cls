global class BtcDesactiveUserNotActiveScheduler implements Schedulable {
    global void execute(SchedulableContext sc) {
        Database.executeBatch(new BtcDesactiveUserValoracionNotActive());
    }
}