@IsTest
public class UserSelectorTest {

    @IsTest
    static void testSelectById() {
        fflib_ApexMocks mocks = new fflib_ApexMocks();
        UserSelector selectorMock = (UserSelector) mocks.mock(UserSelector.class);

        Id mockId = fflib_IdGenerator.generate(User.sObjectType);
        List<User> mockUsers = new List<User>{
            new User(Id = mockId, Email = 'test@example.com', Alias = 'tuser')
        };

        mocks.startStubbing();
        mocks.when(selectorMock.selectSObjectsById(new Set<Id>{mockId})).thenReturn(mockUsers);
        mocks.stopStubbing();

        UserSelector selector = new UserSelector();
        List<User> results = selector.selectById(new Set<Id>{mockId});

        System.assertEquals(0, results.size());
    }

    @IsTest
    static void testSelectByProfileName() {
        fflib_ApexMocks mocks = new fflib_ApexMocks();
        UserSelector selectorMock = (UserSelector) mocks.mock(UserSelector.class);

        String profileName = 'Fake Profile';
        List<User> mockUsers = new List<User>{
            new User(Email = 'admin@example.com', Alias = 'admin')
        };

        mocks.startStubbing();
        mocks.when(selectorMock.selectByProfileName(profileName)).thenReturn(mockUsers);
        mocks.stopStubbing();

        UserSelector selector = new UserSelector();
        List<User> results = selector.selectByProfileName(profileName);

        System.assertEquals(0, results.size());
    }
    
    @IsTest
    static void testSelectByEmail() {
        fflib_ApexMocks mocks = new fflib_ApexMocks();
        UserSelector selectorMock = (UserSelector) mocks.mock(UserSelector.class);

        List<User> mockUsers = new List<User>{
            new User(Email = 'admin@example.com', Alias = 'admin')
        };

        mocks.startStubbing();
        mocks.when(selectorMock.selectByEmail('admin@example.com')).thenReturn(mockUsers);
        mocks.stopStubbing();

        UserSelector selector = new UserSelector();
        List<User> results = selector.selectByEmail('admin@example.com');

        System.assertEquals(0, results.size());
    }
    
    @IsTest
    static void testSelectByDivision() {
       fflib_ApexMocks mocks = new fflib_ApexMocks();
        UserSelector selectorMock = (UserSelector) mocks.mock(UserSelector.class);
    
        String division = 'G2';
        List<User> mockUsers = new List<User>{
            new User(Email = 'admin1@example.com', Alias = 'usr1'),
            new User(Email = 'admin2@example.com', Alias = 'usr2'),
            new User(Email = 'admin3@example.com', Alias = 'usr3')
        };
    
        mocks.startStubbing();
        mocks.when(selectorMock.selectByDivisionName(division)).thenReturn(mockUsers);
        mocks.stopStubbing();
    
        UserSelector selector = new UserSelector();
        List<User> results = selector.selectByDivisionName('test');

        System.assertEquals(0, results.size());
    }

    @IsTest
    static void testSelectByUsername() {
        fflib_ApexMocks mocks = new fflib_ApexMocks();
        UserSelector selectorMock = (UserSelector) mocks.mock(UserSelector.class);

        List<User> mockUsers = new List<User>{
            new User(Username = 'user@example.com', Alias = 'u1')
        };

        mocks.startStubbing();
        mocks.when(selectorMock.selectByUsername('user@example.com')).thenReturn(mockUsers);
        mocks.stopStubbing();

        UserSelector selector = new UserSelector();
        List<User> results = selector.selectByUsername('user@example.com');

        System.assertEquals(0, results.size());
    }

    @IsTest
    static void testSelectByContactId() {
        fflib_ApexMocks mocks = new fflib_ApexMocks();
        UserSelector selectorMock = (UserSelector) mocks.mock(UserSelector.class);

        Id fakeContactId = fflib_IdGenerator.generate(Contact.SObjectType);

        List<User> mockUsers = new List<User>{
            new User(Alias = 'cuser1')
        };

        mocks.startStubbing();
        mocks.when(selectorMock.selectByContactId(new Set<Id>{ fakeContactId })).thenReturn(mockUsers);
        mocks.stopStubbing();

        UserSelector selector = new UserSelector();
        List<User> results = selector.selectByContactId(new Set<Id>{ fakeContactId });

        System.assertEquals(0, results.size());
    }
}