public class PedidoService {
    public static void setPaymentAmounts(List<RevisoPedido__c> pedidos) {
        Set<Id> pedidoIds = new Map<Id, RevisoPedido__c>(pedidos).keySet();

        for (RevisoPedido__c p : pedidos) {
            p.PaidAmount__c = 0;
            p.PendingAmount__c = 0;
        }

        Map<Id, AggregateResult> pendingAmountsByPedidoId = new Map<Id, AggregateResult>(
            [
                SELECT Pedido__c Id, SUM(PaymentAmount__c) pending, COUNT(Id) records
                FROM Payment__c
                WHERE Status__c != '03' AND Pedido__c IN :pedidoIds
                GROUP BY Pedido__c
            ]
        );

        Map<Id, AggregateResult> paidAmountsByPedidoId = new Map<Id, AggregateResult>(
            [
                SELECT Pedido__c Id, SUM(PaymentAmount__c) paid, COUNT(Id) records
                FROM Payment__c
                WHERE Status__c = '03' AND Pedido__c IN :pedidoIds
                GROUP BY Pedido__c
            ]
        );

        for (RevisoPedido__c p : pedidos) {
            if (pendingAmountsByPedidoId.containsKey(p.Id)) {
                p.PendingAmount__c = (Decimal) pendingAmountsByPedidoId.get(p.Id).get('pending');
            }

            if (paidAmountsByPedidoId.containsKey(p.Id)) {
                p.PaidAmount__c = (Decimal) paidAmountsByPedidoId.get(p.Id).get('paid');
            }

            if (p.SituacionPago__c == 'Devuelto') {
                continue;
            }

            // si no tiene cobros
            if (!pendingAmountsByPedidoId.containsKey(p.Id) && !paidAmountsByPedidoId.containsKey(p.Id)) {
                p.SituacionPago__c = null;
            }

            // si el único cobro está pendiente
            if (pendingAmountsByPedidoId.containsKey(p.Id)) {
                p.SituacionPago__c = 'Pendiente';
            }

            // si se genera más de un cobro
            if (
                pendingAmountsByPedidoId.containsKey(p.Id) && (
                    paidAmountsByPedidoId.containsKey(p.Id) ||
                    (Decimal) pendingAmountsByPedidoId.get(p.Id).get('records') > 1
                )
            ) {
                p.SituacionPago__c = 'Fraccionado';
            }

            // si se han pagado todos los cobros
            if (
                !pendingAmountsByPedidoId.containsKey(p.Id) &&
                paidAmountsByPedidoId.containsKey(p.Id) &&
                p.PaidAmount__c > 0
            ) {
                p.SituacionPago__c = 'Cobrado';
            }
        }
    }

    public static void setDepartment(List<RevisoPedido__c> pedidos) {
        Set<Id> contactIds = new Set<Id>();
        for (RevisoPedido__c p : pedidos) {
            if (String.isNotEmpty(p.PersonAccount__c) && String.isBlank(p.Departamento__c)) {
                contactIds.add(p.PersonAccount__c);
            }
        }

        Map<Id, Contact> contacts = new Map<Id, Contact>(
            [
                SELECT Id, Account.Province__pc
                FROM Contact
                WHERE Id IN :contactIds AND Account.IsPersonAccount = TRUE AND Account.Province__pc != NULL
            ]
        );

        for (RevisoPedido__c p : pedidos) {
            // No recalcular si ya viene informado
            if (String.isNotBlank(p.Departamento__c)) {
                continue;
            }

            String province = '';
            if (contacts.containsKey(p.PersonAccount__c)) {
                province = contacts.get(p.PersonAccount__c).Account.Province__pc;
            }

            p.Departamento__c = AccountService.getDepartment(province);
        }
    }

    public static void sendBellNotifications(List<RevisoPedido__c> pedidos) {
        List<CustomNotificationType> notifications = new List<CustomNotificationType>(
            [
                SELECT Id, DeveloperName
                FROM CustomNotificationType
                WHERE DeveloperName = 'NewFinalFeesOrder'
            ]
        );

        System.Domain domainInfo = System.DomainParser.parse(URL.getOrgDomainUrl());
        String suffix = domainInfo.getSandboxName();

        List<User> recipents = new List<User>(
            [
                SELECT Id
                FROM User
                WHERE
                    IsActive = TRUE
                    AND Username = :String.isBlank(suffix)
                        ? 'omf@campmanyabogados.com'
                        : 'omf@campmanyabogados.com.' + suffix
            ]
        );

        if (notifications.isEmpty() || recipents.isEmpty()) {
            return;
        }

        for (RevisoPedido__c p : pedidos) {
            if (p.Type__c == '02') {
                Messaging.CustomNotification n = new Messaging.CustomNotification();

                n.setTitle('Nuevo Pedido');
                n.setBody('Se ha creado un nuevo pedido relacionado con honorarios finales.');
                n.setNotificationTypeId(notifications[0].Id);
                n.setTargetId(p.Id);
                n.send(new Set<String>{ recipents[0].Id });
            }
        }
    }
}