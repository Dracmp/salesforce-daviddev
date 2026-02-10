global class BTCAccountPhoneClean implements Database.Batchable<SObject> {

    global Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator([
            SELECT Id, PersonMobilePhone, Phone
            FROM Account
            WHERE PersonMobilePhone != null OR Phone != null
        ]);
    }

    global void execute(Database.BatchableContext bc, List<Account> scope) {
        List<Account> toUpdate = new List<Account>();

        for (Account acc : scope) {
            Boolean changed = false;

            if (acc.Phone != null) {
                String nuevo = limpiar(acc.Phone);
                if (nuevo != acc.Phone) {
                    acc.Phone = nuevo;
                    changed = true;
                }
            }

            if (acc.PersonMobilePhone != null) {
                String nuevo = limpiar(acc.PersonMobilePhone);
                if (nuevo != acc.PersonMobilePhone) {
                    acc.PersonMobilePhone = nuevo;
                    changed = true;
                }
            }

            if (changed) {
                toUpdate.add(acc);
            }
        }

        if (!toUpdate.isEmpty()) {
            update toUpdate;
        }
    }

    global void finish(Database.BatchableContext bc) {
        System.debug('Finalizado batch.');
    }

    private String limpiar(String tel) {
        String cleaned = '';
        for (Integer i = 0; i < tel.length(); i++) {
            String c = tel.substring(i, i + 1);
            if (c == '+' || c.isNumeric()) {
                cleaned += c;
            }
        }

        String formatted = '';
        if (cleaned.startsWith('+34')) {
            if (cleaned.startsWith('+3434')) {
                formatted = '+34' + cleaned.substring(4);
            } else {
                formatted = cleaned;
            }
        } else if (cleaned.startsWith('34')) {
            formatted = '+34' + cleaned.substring(2);
        } else if (cleaned.startsWith('+')) {
            formatted = '+34' + cleaned.substring(1);
        } else {
            formatted = '+34' + cleaned;
        }

        if (formatted.length() > 12) {
            formatted = formatted.substring(0, 12);
        }

        return formatted;
    }
}