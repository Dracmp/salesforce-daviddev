public class Pedidos {
    public class PaymentAmounts implements TriggerAction.BeforeUpdate {
        public void beforeUpdate(List<RevisoPedido__c> newList, List<RevisoPedido__c> oldList) {
            PedidoService.setPaymentAmounts(newList);
        }
    }

    public class SetDepartment implements TriggerAction.BeforeUpdate, TriggerAction.BeforeInsert {
        public void beforeUpdate(List<RevisoPedido__c> newList, List<RevisoPedido__c> oldList) {
            PedidoService.setDepartment(newList);
        }
        public void beforeInsert(List<RevisoPedido__c> newList) {
            PedidoService.setDepartment(newList);
        }
    }

    public class BellNotifications implements TriggerAction.AfterInsert {
        public void afterInsert(List<RevisoPedido__c> newList) {
            PedidoService.sendBellNotifications(newList);
        }
    }
}