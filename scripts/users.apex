Map<String,Id> profiles = new Map<String,Id>();
for(Profile p : [SELECT Id,Name FROM Profile WHERE Name IN ('Minimum Access - Salesforce','Standard Platform User')]) profiles.put(p.Name,p.Id);
Map<String,Id> roles = new Map<String,Id>();
for(UserRole r : [SELECT Id,DeveloperName FROM UserRole WHERE DeveloperName LIKE 'Licensing_%']) roles.put(r.DeveloperName,r.Id);
Map<String,Id> sets = new Map<String,Id>();
for(PermissionSet p : [SELECT Id,Name FROM PermissionSet WHERE Name LIKE 'Lumina_%_Access']) sets.put(p.Name,p.Id);
List<User> staff = new List<User>();
for(String role : new List<String>{'Pricing','Coordinator','Rights'}) {
    String login = 'licensing.' + role.toLowerCase() + '.' + UserInfo.getOrganizationId() + '@example.invalid';
    if([SELECT COUNT() FROM User WHERE Username=:login] == 0)
        staff.add(new User(FirstName='Lumina',LastName=role,Username=login,Email=login,
            UserPermissionsSFContentUser=false, Alias='lic'+role.left(4), ProfileId=profiles.get(role=='Pricing'?'Minimum Access - Salesforce':'Standard Platform User'),
            UserRoleId=roles.get('Licensing_'+role),TimeZoneSidKey='Asia/Kolkata',
            LocaleSidKey='en_IN',EmailEncodingKey='UTF-8',LanguageLocaleKey='en_US'));
}
insert staff;
List<PermissionSetAssignment> grants = new List<PermissionSetAssignment>();
List<GroupMember> members = new List<GroupMember>();
for(User u : staff) {
    grants.add(new PermissionSetAssignment(AssigneeId=u.Id,PermissionSetId=sets.get('Lumina_'+u.LastName+'_Access')));
    if(u.LastName=='Pricing') {
        for(Group g : [SELECT Id FROM Group WHERE DeveloperName IN ('Lumina_Pricing','Lumina_Reviewers') AND Type IN ('Queue','Regular')])
            members.add(new GroupMember(GroupId=g.Id,UserOrGroupId=u.Id));
    }
}
insert grants;
insert members;
System.debug('Added '+staff.size()+' licensing users and '+members.size()+' memberships');

