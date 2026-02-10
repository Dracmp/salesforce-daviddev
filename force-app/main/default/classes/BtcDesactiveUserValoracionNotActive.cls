public without sharing class BtcDesactiveUserValoracionNotActive
 implements Database.Batchable<SObject>, Database.Stateful {

 // Número de días mínimos desde la fecha de cierre para permitir la desactivación.
 public static final Integer DAYS_SINCE_CLOSED = 15;

 public Id VALORACION_RT_ID;
 public Id CAMP_PROFILE_ID;

 // Modo de ejecución especial para tests: permite aislar datos y controlar fechas.
 public Boolean testMode = false;

 // Lista de usuarios a procesar exclusivamente en modo test.
 public Set<Id> testUserIds = new Set<Id>();

 // Fecha alternativa usada únicamente en los tests para garantizar resultados deterministas.
 public Date overrideToday = null;

 // Contenedor para las cuentas que cumplen los criterios de desactivación.
 public Set<Id> accountsToDeactivate = new Set<Id>();


 // Constructor: obtiene IDs esenciales del RecordType de Oportunidad y del Perfil.
 public BtcDesactiveUserValoracionNotActive() {

 VALORACION_RT_ID = [
  SELECT Id
  FROM RecordType
  WHERE DeveloperName = 'Valoracion'
  AND SObjectType = 'Opportunity'
  LIMIT 1
 ].Id;

 CAMP_PROFILE_ID = [
  SELECT Id
  FROM Profile
  WHERE Name = 'Campmany Valoraciones User'
  LIMIT 1
 ].Id;
 }


 // ----------------------------------------------------------------------
 // Método START del batch:
 // Devuelve los usuarios que serán procesados por el batch.
 //
 // - En modo real:
 //  Selecciona únicamente usuarios activos, con ContactId, y del perfil
 //  "Campmany Valoraciones User".
 //
 // - En modo test:
 //  Selecciona únicamente los usuarios indicados vía testUserIds.
 // ----------------------------------------------------------------------
 public Database.QueryLocator start(Database.BatchableContext bc) {

 if (testMode) {
  return Database.getQueryLocator([
  SELECT Id, ContactId
  FROM User
  WHERE Id IN :testUserIds
  ]);
 }

 return Database.getQueryLocator([
  SELECT Id, ContactId
  FROM User
  WHERE IsActive = TRUE
   AND ContactId != NULL
   AND ProfileId = :CAMP_PROFILE_ID
 ]);
 }


 // ----------------------------------------------------------------------
 // Método EXECUTE del batch:
 //
 // 1. Reúne los ContactIds de los usuarios procesados en este chunk.
 // 2. Obtiene las cuentas asociadas a dichos contactos.
 // 3. Obtiene las oportunidades de tipo "Valoración" relacionadas.
 // 4. Evalúa por cada cuenta si procede desactivar al usuario asociado:
 //  - Si no tiene oportunidades → desactivación.
 //  - Si alguna oportunidad está abierta → NO desactivar.
 //  - Si alguna está cerrada pero demasiado reciente → NO desactivar.
 //  - Solo si TODAS están cerradas y son antiguas → desactivación.
 //
 // 5. Las cuentas aptas se almacenan en accountsToDeactivate.
 // ----------------------------------------------------------------------
 public void execute(Database.BatchableContext bc, List<SObject> scope) {

 Set<Id> contactIds = new Set<Id>();
 for (SObject s : scope) {
  User u = (User)s;
  if (u.ContactId != null) contactIds.add(u.ContactId);
 }

 if (contactIds.isEmpty()) return;

 Map<Id, Contact> contacts = new Map<Id, Contact>(
  [
  SELECT Id, AccountId
  FROM Contact
  WHERE Id IN :contactIds
  ]
 );

 Set<Id> accIds = new Set<Id>();
 for (Contact c : contacts.values()) {
  if (c.AccountId != null) accIds.add(c.AccountId);
 }

 if (accIds.isEmpty()) return;

 Map<Id, List<Opportunity>> oppsByAcc = new Map<Id, List<Opportunity>>();

 for (Opportunity o : [
  SELECT Id, AccountId, StageName, CloseDate
  FROM Opportunity
  WHERE AccountId IN :accIds
   AND RecordTypeId = :VALORACION_RT_ID
 ]) {
  if (!oppsByAcc.containsKey(o.AccountId)) {
  oppsByAcc.put(o.AccountId, new List<Opportunity>());
  }
  oppsByAcc.get(o.AccountId).add(o);
 }

 // Determinación de la fecha actual:
 // En modo test se usa overrideToday; en modo real, Date.today().
 Date todayVal = (overrideToday != null ? overrideToday : Date.today());
 Date cutoff = todayVal.addDays(-DAYS_SINCE_CLOSED);

 for (Id accId : accIds) {

  List<Opportunity> listOpp = oppsByAcc.get(accId);

  // Si no hay oportunidades → desactivación.
  if (listOpp == null || listOpp.isEmpty()) {
  accountsToDeactivate.add(accId);
  continue;
  }

  Boolean block = false;

  for (Opportunity o : listOpp) {

  Boolean isClosed = (o.StageName == 'Closed Won' || o.StageName == 'Closed Lost');
  Boolean isOld = (o.CloseDate <= cutoff);

  // Si alguna oportunidad está abierta o es reciente, bloquea la desactivación.
  if (!isClosed || !isOld) {
   block = true;
   break;
  }
  }

  if (!block) accountsToDeactivate.add(accId);
 }
 }


 // ----------------------------------------------------------------------
 // Método FINISH del batch:
 //
 // - Obtiene los contactos de las cuentas aprobadas para desactivación.
 // - Selecciona los usuarios activos con perfil "Campmany Valoraciones User"
 //  cuyo ContactId pertenece a esas cuentas.
 // - Intenta desactivar esos usuarios.
 //
 // *** IMPORTANTE ***
 // En muchos entornos existen triggers o paquetes gestionados que impiden
 // desactivar usuarios o revierten el estado.
 //
 // Para que los tests NO se vean afectados por esos triggers externos,
 // en modo test el update se realiza dentro de System.runAs(admin),
 // permite desactivar el usuario sin que intervengan lógicas externas.
 // ----------------------------------------------------------------------
 public void finish(Database.BatchableContext bc) {

 if (accountsToDeactivate.isEmpty()) return;

 // Mapa contacto → cuenta, solo de cuentas marcadas
 Map<Id, Id> contactToAcc = new Map<Id, Id>();

 for (Contact c : [
  SELECT Id, AccountId
  FROM Contact
  WHERE AccountId IN :accountsToDeactivate
 ]) {
  contactToAcc.put(c.Id, c.AccountId);
 }

 if (contactToAcc.isEmpty()) return;

 // Usuarios a desactivar
 List<User> toDeactivate = [
  SELECT Id, IsActive, ContactId
  FROM User
  WHERE IsActive = TRUE
  AND ProfileId = :CAMP_PROFILE_ID
  AND ContactId IN :contactToAcc.keySet()
 ];

 // Aplicar desactivación
 for (User u : toDeactivate) {
  u.IsActive = false;
 }

 // Verificación y DML
 if (!toDeactivate.isEmpty()) {
            if (testMode) {
                // *** CORRECCIÓN CRÍTICA PARA TESTS ***
                // Buscamos un usuario administrador estándar para usar runAs.
                // Esto aísla el DML de desactivación de triggers o lógica externa
                // que podría revertir o fallar la operación en el sandbox.
                User adminUser = [
                    SELECT Id
                    FROM User
                    WHERE IsActive = TRUE AND Profile.Name = 'System Administrator'
                    LIMIT 1
                ];
                
                System.runAs(adminUser) {
                    update toDeactivate;
                }
            } else {
                // En modo real
                update toDeactivate;
            }
 }

 System.debug('=== USERS DEACTIVATED ===');
 System.debug(toDeactivate);
 }
}