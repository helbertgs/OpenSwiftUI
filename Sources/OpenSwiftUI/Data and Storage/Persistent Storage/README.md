# Persistent storage
Store data for use across sessions of your app.
# Overview
The operating system provides ways to store data when your app closes, so that when people open your app again later, they can continue working without interruption. 
The mechanism that you use depends on factors like what and how much you need to store, whether you need serialized or random access to the data, and so on.

You use the same kinds of storage in a OpenSwiftUI app that you use in any other app. 
For example, you can access files on disk using the [FileManager]() interface. 
However, OpenSwiftUI also provides conveniences that make it easier to use certain kinds of persistent storage in a declarative environment. SceneStorage
