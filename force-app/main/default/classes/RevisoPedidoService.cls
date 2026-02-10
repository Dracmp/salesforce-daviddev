public with sharing class RevisoPedidoService {
    
    public interface RevisoPedidoServiceInterface {
        
        RevisoPedido__c newPedido(CreationRevisoDTO dto);
        List<RevisoPedido__c> newPedidos(List<CreationRevisoDTO> dtos);
        Map<String,Object> createAndCommit(CreationRevisoDTO dto);
        Map<String,Object> createAndCommit(List<CreationRevisoDTO> dtos);
    }
    
    
    public class CreationRevisoDTO {
       
        public Id          accountId;          
        public Decimal     precio;
        
        public String      provincia;
        public String      departamento;
        public Id          personAccountId;
        public Id          asesorId;
        public Id          abogadoId;
        public Id          ownerId;
        public Id          oportunidadId;
        public String      claseServicio;
        public String      type;
        public String      situacionPago;
        public Date        fechaPedido;
        public String      nombre;
        public String      stripeChargeId;
        public Map<String,Object> extras = new Map<String,Object>(); 
    }
    
    public without sharing class RevisoPedidoServiceImpl implements RevisoPedidoServiceInterface {
        
        public RevisoPedido__c newPedido(CreationRevisoDTO dto) {
            return buildPedido(dto);
        }
        
        public List<RevisoPedido__c> newPedidos(List<CreationRevisoDTO> dtos) {
            List<RevisoPedido__c> pedidos = new List<RevisoPedido__c>();
            for (CreationRevisoDTO dto : dtos) {
                pedidos.add(buildPedido(dto));
            }
            return pedidos;
        }
    
        public Map<String,Object> createAndCommit(CreationRevisoDTO dto) {
            return createAndCommit(new List<CreationRevisoDTO>{ dto });
        }
        
        public Map<String,Object> createAndCommit(List<CreationRevisoDTO> dtos) {
            Map<String,Object> result = new Map<String,Object>();
            Savepoint sp = Database.setSavepoint();
            
            fflib_SObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
            new List<Schema.SObjectType>{ RevisoPedido__c.SObjectType }
            );
            
            List<RevisoPedido__c> pedidos = newPedidos(dtos);
            try {
                for (RevisoPedido__c p : pedidos) {
                    uow.registerNew(p);
                }
                uow.commitWork();
                
                result.put('success', true);
                List<Id> ids = new List<Id>();
                for (RevisoPedido__c p : pedidos) ids.add(p.Id);
                result.put('pedidoIds', ids);
            } catch (Exception e) {
                Database.rollback(sp);
                result.put('success', false);
                result.put('error', e.getMessage());
            }
            return result;
        }
        
        
        private RevisoPedido__c buildPedido(CreationRevisoDTO dto) {
            validate(dto);
            
            if (dto.provincia == null) {
                dto.provincia = fetchProvincia(dto.accountId);
            }
            if (dto.fechaPedido == null) {
                dto.fechaPedido = Date.today();
            }
            if (dto.situacionPago == null) {
                dto.situacionPago = (dto.precio == null || dto.precio == 0) ? null : 'Pendiente';
            }
            String departamento = dto.departamento;
            if (String.isBlank(departamento)) {
                departamento = AccountService.getDepartment(dto.provincia);
            }
            
            RevisoPedido__c p = new RevisoPedido__c();
            p.PersonAccount__c        = dto.accountId;
            p.Departamento__c   = departamento;
            p.Precio__c         = dto.precio;
            p.PersonAccount__c  = dto.personAccountId;
            p.OwnerId           = dto.ownerId != null ? dto.ownerId : dto.asesorId;
            p.Asesor__c         = dto.asesorId;
            p.Abogado__c        = dto.abogadoId;
            p.Oportunidad__c    = dto.oportunidadId;
            p.Clase_Servicio__c = dto.claseServicio;
            p.Type__c           = dto.type;
            p.SituacionPago__c  = dto.situacionPago;
            p.Fecha_pedido__c   = dto.fechaPedido;
            p.StripeChargeId__c = dto.stripeChargeId;
            p.Name              = dto.nombre;
            
            if (dto.extras != null && !dto.extras.isEmpty()) {
                Schema.SObjectType objType = RevisoPedido__c.SObjectType;
                Map<String,Schema.SObjectField> fMap = objType.getDescribe().fields.getMap();
                for (String key : dto.extras.keySet()) {
                    if (fMap.containsKey(key)) {
                        p.put(key, dto.extras.get(key));
                    }
                }
            }
            return p;
        }
        
        
        private void validate(CreationRevisoDTO dto) {
            if (dto == null) {
                throw new IllegalArgumentException('DTO is null');
            }
            if (dto.accountId == null) {
                throw new IllegalArgumentException('CreationRevisoDTO.accountId is required');
            }
            if (dto.precio == null) {
                throw new IllegalArgumentException('CreationRevisoDTO.precio is required');
            }
        }
        
        private String fetchProvincia(Id accountId) {
            if (accountId == null) return null;
            Account acc = [
            SELECT Province__pc
            FROM   Account
            WHERE  Id = :accountId
            LIMIT  1
        ];
            return acc.Province__pc;
        }
    }
    
}