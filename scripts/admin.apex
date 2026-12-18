Id me = UserInfo.getUserId();
Set<Id> assigned = new Set<Id>();
for(PermissionSetAssignment p : [SELECT PermissionSetId FROM PermissionSetAssignment WHERE AssigneeId=:me])
    assigned.add(p.PermissionSetId);
List<PermissionSetAssignment> grants = new List<PermissionSetAssignment>();
for(PermissionSet p : [SELECT Id FROM PermissionSet WHERE Name IN ('Lumina_Coordinator_Access','Lumina_Rights_Access','Lumina_Pricing_Access')]) {
    if(!assigned.contains(p.Id)) grants.add(new PermissionSetAssignment(PermissionSetId=p.Id, AssigneeId=me));
}
insert grants;
Group queue = [SELECT Id FROM Group WHERE DeveloperName='Lumina_Pricing' AND Type='Queue'];
if([SELECT COUNT() FROM GroupMember WHERE GroupId=:queue.Id AND UserOrGroupId=:me]==0)
    insert new GroupMember(GroupId=queue.Id, UserOrGroupId=me);
System.debug('Licensing admin ready');
