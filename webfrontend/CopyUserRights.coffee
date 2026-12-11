class ez5.CopyUserRights extends ez5.UserPlugin

  getTabs: (tabs) ->

    form = new CUI.Form
      data: {}
      name: "copy_user_copy_rights"
      fields: [
        type: UserGroupSelector
        name: "sourceuserforcopytransition"
        aclWhoManager: new AclWhoManager(who_filter: ["user"])
        form:
          label: $$('copy-user-rights.form.label')
          hint: $$('copy-user-rights.form.hint')
      ]
    form.start()

    button = new CUI.Button
        text: $$('copyuserrightsbutton.text')
        class: 'copyuserrightsbutton'
        icon_left: new CUI.Icon(class: 'fa-clone')
        tooltip:
            text: $$('copyuserrightsbutton.tooltip')            
        onClick: (evt, btn) =>
            sourceField = form.getFieldsByName("sourceuserforcopytransition")[0]
            sourceUser = sourceField?.getValue()
            sourceUserID = sourceUser?.user?._id
            if ! sourceUserID
                CUI.toaster({text: $$('copyuserrightsbutton.select_user'), show_ms: 3000})
                return

            targetUserId = @opts?.user?.id
            if ! targetUserId
                CUI.toaster({text: $$('copyuserrightsbutton.error'), show_ms: 3000})
                return

            accessToken = ez5.session?.token ? ez5.session?.data?.access_token
            unless accessToken
                console.error('Cannot fetch users: access token is missing')
                CUI.toaster({text: $$('copyuserrightsbutton.load_error'), show_ms: 3000})
                return

            fetchUser = (id) ->
                fetch("/api/v1/user/#{encodeURIComponent(id)}", {
                    method: 'GET'
                    headers:
                        'Accept': 'application/json'
                        'Authorization': "Bearer #{accessToken}"
                }).then((response) ->
                    if not response.ok
                        throw new Error("User API returned status #{response.status}")
                    return response.json()
                )

            return Promise.all([fetchUser(sourceUserID), fetchUser(targetUserId)]).then(([sourceUserData, targetUserData]) ->
                source = sourceUserData?[0]
                target = targetUserData?[0]
                unless Array.isArray(sourceUserData) and sourceUserData.length is 1 and
                    Array.isArray(targetUserData) and targetUserData.length is 1 and
                    String(source?.user?._id) is String(sourceUserID) and
                    String(target?.user?._id) is String(targetUserId) and
                    Array.isArray(source?._groups) and
                    source?._system_rights? and typeof source._system_rights is 'object' and not Array.isArray(source._system_rights)
                        throw new Error('Unexpected user API response')
                

                targetWithRights = Object.assign({}, target,
                    _groups: source._groups
                    _system_rights: source._system_rights                    
                )
                targetWithRights.user._version = target.user._version + 1

                delete targetWithRights._created_at
                delete targetWithRights._updated_at

                return fetch('/api/v1/user', {
                    method: 'POST'
                    headers:
                        'Accept': 'application/json'
                        'Content-Type': 'application/json'
                        'Authorization': "Bearer #{accessToken}"
                    body: JSON.stringify([targetWithRights])
                }).then((response) ->
                    unless response.ok
                        throw new Error("User API returned status #{response.status}")
                    CUI.toaster({text: $$('copyuserrightsbutton.copied'), show_ms: 3000})

                    # Successfully copied user rights
                    CUI.confirm({ text: $$('copyuserrightsbutton.copied') }).done(=>
                        # reload page
                        location.reload()
                    )

                )
            ).catch((error) ->
                console.error('Error copying user rights:', error)
                CUI.toaster({text: $$('copyuserrightsbutton.error'), show_ms: 3000})
            )

    layout = new CUI.VerticalLayout
      top:
        content: form
      center:
        content: button

    tabs.push
      name: "copy-user-rights"
      text: $$("copy-user-rights.tab")
      content: =>
        layout
    return

User.plugins.registerPlugin(ez5.CopyUserRights)
