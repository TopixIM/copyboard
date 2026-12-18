
{}
  :about "|Machine-generated snapshot. Do not edit directly — changes will be overwritten. Use `calcit query` to inspect and `calcit edit`/`calcit tree` to modify. Run `calcit docs agents --contract` before mutations; use `--full` for first orientation or changed contract digest. Manual edits must follow format and schema conventions, then run `calcit edit format`."
  :package |app
  :entries $ {}
    :default $ {} (:description |) (:init-fn 'app.client/main!) (:mode :js) (:reload-fn 'app.client/reload!) (:target :browser)
      :feature-policy $ {}
      :modules $ [] |respo.calcit/ |recollect/ |respo-ui.calcit/ |ws-edn.calcit/ |cumulo-util.calcit/ |respo-message.calcit/ |cumulo-reel.calcit/ |respo-feather.calcit/ |alerts.calcit/ |js-ffi/
      :type-slots $ {} $ :dispatch-op 'app.schema/UiOp
    :server $ {} (:description |) (:init-fn 'app.server/main!) (:mode :native) (:reload-fn 'app.server/reload!) (:target :native)
      :feature-policy $ {}
      :modules $ [] |recollect/ |cumulo-util.calcit/ |cumulo-reel.calcit/ |calcit.std/ |calcit-wss/ |calcit-http/
      :type-slots $ {}
  :files $ {}
    'app.client $ %{} 'FileEntry
      :defs $ {}
        '*preview-data $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defref *preview-data ([])
          :examples $ []
          :schema $ quote $ Ref
            List $ Map Tag schema/DataValue
        '*states $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defref *states ({})
          :examples $ []
          :schema $ quote $ Ref (Map Tag respo.schema/StateValue)
        '*store $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defref *store (app.schema/ViewState :initial)
          :examples $ []
          :schema $ quote $ Ref schema/ViewState
        '*store-twig $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defref *store-twig None
          :examples $ []
          :schema $ quote $ Ref (Option recollect.edn-diff/TwigVal)
        'connect! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn connect! ()
            let
                parse-url $ js-cast url-parse $ Fn String Bool (-> JsObject) (:features :js-ffi)
                url-obj $ parse-url (contract/expect-string "|location href" js/location.href) true
                query $ contract/object-field "|connection URL" url-obj |query
                raw-host $ contract/object-field "|connection query" query |host
                raw-port $ contract/object-field "|connection query" query |port
                host $ if (js-present? raw-host) (contract/expect-string "|connection host" raw-host) (contract/expect-string "|location hostname" js/location.hostname)
                port $ if (js-present? raw-port) (contract/expect-string "|connection port" raw-port)
                  str $ :port config/site
              let
                  on-open $ fn (event) (simulate-login!) &unit
                  on-close $ fn (event) (reset! *store-twig None)
                    reset! *store $ app.schema/ViewState :offline
                    render-app!
                    js/console.error "|Lost connection!"
                    , &unit
                  on-data $ fn (raw)
                    on-server-data $ schema/decode-server-event raw
                    , &unit
                ws-edn.client/ws-connect-typed!
                  if config/dev? (str |ws:// host |: port) |wss://cp.topix.im/ws
                  ws-edn.client/ClientConfig :retry-base-ms None :retry-max-ms None :retry-jitter None :heartbeat-timeout-ms None :class-mapper $ {}
                  ws-edn.client/ClientCallbacks :on-open (Some on-open) :on-close (Some on-close) :on-error None :on-data $ Some on-data
            , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'dispatch! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn dispatch! (op)
            match op
              (app.schema/LocalOp action)
                match action
                  (:states cursor s)
                    do
                      reset! *states $ update-states @*states cursor s
                      render-app!
                  (:effect/connect) (connect!)
              (app.schema/RemoteOp action)
                ws-send! $ schema/remote-op-to-wire action
              (app.schema/ServiceOp action)
                ws-send! $ schema/service-op-to-wire action
            , &unit
          :examples $ []
          :schema $ quote $ Fn schema/UiOp (-> Unit) (:features :io :js-ffi :state)
        'load-preview-data! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn load-preview-data! ()
            match
              try-js $ let
                  response $ calcit.js/js-await $ js/fetch (if config/dev? |http://localhost:11030/ |/apis/query)
                  text $ decode-map-as
                    calcit.js/js-await $ .!text response
                    , String
                  parsed $ match (edn:parse text)
                    (:ok edn) (schema/edn->tag-map edn)
                    (:err _) ({})
                  empty-snippets $ []
                  snippets $ .unwrap-or (get parsed :snippets-list) empty-snippets
                reset! *preview-data $ match
                  try-decode-map-as snippets $ List $ Map Tag app.schema/DataValue
                  (:ok xs) xs
                  (:err _) ([])
                render-app!
                , &unit
              (:ok _) &unit
              (:err error)
                do (js/console.warn |Failed-to-load-preview-data error)
                  reset! *preview-data $ []
                  render-app!
                  , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state) (:async) (:open :decode)
        'main! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn main! ()
            println "|Running mode:" $ if config/dev? |dev |release
            load-preview-data!
            if config/dev? $ calcit.js/load-console-formatter!
            render-app!
            connect!
            on-page-touch $ fn ()
              when
                = @*store $ app.schema/ViewState :offline
                connect!
              , &unit
            visibility-heartbeat
              fn () $ match @*store
                (:ready _)
                  dispatch! $ app.schema/ServiceOp :effect/ping
                _ &unit
              , 3000
            println "|App started!"
            js/setTimeout read-from-clipboard! 500
            , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'mount-target $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def mount-target
            narrow-element $ .unwrap $ query-selector |.app
          :examples $ []
          :schema $ quote respo.dom/DomElement
        'on-server-data $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn on-server-data (event)
            match event
              (:patch changes)
                do
                  when config/dev? $ js/console.log |Changes changes
                  let
                      base $ match @*store-twig
                        (:some t) t
                        (:none) (recollect.edn-diff/TwigVal :nil)
                    match (try-patch-twig-val base changes)
                      (:ok next-twig)
                        do
                          reset! *store-twig $ Some next-twig
                          reset! *store $ app.schema/ViewState :ready $ schema/twig-val->tag-map next-twig
                          render-app!
                      (:err err)
                        js/console.error "|Patch failed:" $ twig-patch-error-message err
              (:effect/pong) &unit
            , &unit
          :examples $ []
          :schema $ quote $ Fn schema/ServerEvent (-> Unit) (:features :io :js-ffi :state)
        'read-from-clipboard! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn read-from-clipboard! ()
            match
              calcit.js/js-await $ clipboard-read-text!
              (:ok text)
                respo.controller.client/send-to-component! $ any:box $ app.schema/ClipboardEvent :clipboard/read text
              (:err error) (js/console.warn |Clipboard-read-skipped error)
            , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state) (:async)
        'reload! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn reload! ()
            let
                show-hud! $ js-cast hud! $ Fn String (JsNullish String) (-> Unit) (:features :js-ffi)
              if
                or
                  .some? $ js-nullish->option client-errors
                  .some? $ js-nullish->option server-errors
                show-hud! |error $ str client-errors &newline server-errors
                do (show-hud! |inactive nil) (clear-cache!) (render-app!) (println "|Code updated.") (show-hud! |ok~ nil)
            , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'render-app! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn render-app! ()
            render-with! mount-target
              fn () $ comp-container
                .unwrap-or (get @*states :states)
                  assert-type ({}) respo.schema/StateValue
                , @*store @*preview-data
              , dispatch!
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'simulate-login! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn simulate-login! ()
            match
              storage-get $ decode-map-as (:storage-key config/site) 'String
              (:some raw)
                do (println "|Found storage.")
                  match (edn:parse raw)
                    (:ok edn)
                      dispatch! $ app.schema/RemoteOp :user/log-in $ schema/decode-credentials (schema/edn->data-value edn) false
                    (:err _) &unit
              (:none) (println "|Found no storage.")
            , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.client
          :require
            respo.core :refer $ render-with! clear-cache! realize-ssr!
            respo.cursor :refer $ update-states
            app.comp.container :refer $ comp-container
            app.schema :as schema
            app.config :as config
            ws-edn.client :refer $ ws-connect! ws-send!
            cumulo-util.core :refer $ on-page-touch visibility-heartbeat
            |url-parse :default url-parse
            |bottom-tip :default hud!
            |./calcit.build-errors :default client-errors
            |../js-out/calcit.build-errors :default server-errors
            js-ffi.browser :refer $ query-selector storage-get clipboard-read-text!
            respo.ffi.browser :refer $ narrow-element
            js-ffi.contract :as contract
            recollect.edn-diff :refer $ try-patch-twig-val twig-patch-error-message
    'app.comp.container $ %{} 'FileEntry
      :defs $ {}
        'comp-container $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-container (states store preview-data)
            match store
              (:ready store)
                let
                    session $ decode-map-as
                      .unwrap-or (get store :session) ({})
                      Map Tag app.schema/DataValue
                    router $ decode-map-as
                      .unwrap-or (get store :router) ({})
                      Map Tag app.schema/DataValue
                    user $ decode-map-as
                      .unwrap-or (get store :user) ({})
                      Map Tag app.schema/DataValue
                    logged-in? $ decode-map-as
                      .unwrap-or (get store :logged-in?) false
                      , 'Bool
                    count-members $ decode-map-as
                      .unwrap-or (get store :count) 0
                      , 'Number
                    snippets $ decode-map-as
                      .unwrap-or (get store :snippets) ([])
                      List $ Map Tag app.schema/DataValue
                    show-all? $ decode-map-as
                      .unwrap-or (get store :show-all?) false
                      , 'Bool
                    color $ decode-map-as
                      .unwrap-or (get store :color) |white
                      , 'String
                    reel-length $ decode-map-as
                      .unwrap-or (get store :reel-length) 0
                      , 'Number
                  div
                    {} $ :class-name $ str-spaced css/global css/fullscreen css/column
                    comp-navigation (>> states :nav) user logged-in? count-members false
                    div
                      {} $ :class-name $ str-spaced css/expand css/column
                      if logged-in?
                        match
                          match
                            try-decode-map-as
                              .unwrap-or (get router :name) :unknown
                              quote Tag
                            (:ok tag) tag
                            (:err _) :unknown
                          :home $ assert-type
                            comp-home (>> states :snippets) snippets show-all? $ Some user
                            , respo.schema/ChildNode
                          :profile $ assert-type
                            comp-profile user $ decode-map-as
                              .unwrap-or (get router :data) ({})
                              Map Number String
                            , respo.schema/ChildNode
                          _ $ assert-type
                            <> $ str router
                            , respo.schema/ChildNode
                        assert-type
                          div ({})
                            Some $ comp-preview (>> states :preview) preview-data :login
                            comp-login $ >> states :login
                          , respo.schema/ChildNode
                      comp-status-color color
                      if dev?
                        Some $ comp-inspect |Store store $ {} (:bottom 40) (:left 0) (:max-width |100%)
                        , None
                      comp-messages
                        decode-map-as
                          .unwrap-or (get session :messages) ({})
                          Map String app.schema/DataValue
                        {}
                        fn (info d!)
                          fn-type $ Fn (Map Tag respo-message.schema/MessageField)
                            Fn app.schema/UiOp $ -> Unit
                            -> Unit
                          d! $ app.schema/RemoteOp :session/remove-message $ decode-map-as
                            .unwrap $ get info :id
                            , String
                          , &unit
                      if dev?
                        Some $ comp-reel reel-length $ {} (:bottom 40)
                        , None
              (:initial)
                comp-preview (>> states :preview) preview-data :connecting
              (:offline)
                comp-preview (>> states :preview) preview-data :connecting
          :examples $ []
          :schema $ quote $ Fn respo.schema/StateValue app.schema/ViewState
            List $ Map Tag app.schema/DataValue
            -> respo.schema/Component
            :features :io :state
        'comp-preview $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn comp-preview (states preview-data stage)
            div ({})
              div $ {} $ :style
                {}
                  :height $ if (= stage :login) 144 176
                  :margin-bottom 8
                  :background-color $ hsl 0 0 90
                  :margin-top 24
              comp-home states preview-data true None
          :examples $ []
          :schema $ quote $ Fn respo.schema/States
            List $ Map Tag app.schema/DataValue
            , Tag (-> respo.schema/Element) (:features :io :state)
        'comp-status-color $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-status-color (color)
            div $ {} (:class-name style-status-buble)
              :style $ {} $ :background-color color
          :examples $ []
          :schema $ quote $ Fn String (-> respo.schema/Component)
        'style-body $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def style-body
            {} $ :padding "|8px 16px"
          :examples $ []
          :schema $ quote $ Map Tag String
        'style-status-buble $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstyle style-status-buble
            {} $ |& $ {} (:width 16) (:height 16) (:position :absolute) (:bottom 10) (:left 10) (:border-radius |8px) (:opacity 0.8)
          :examples $ []
          :schema $ quote String
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.comp.container
          :require
            respo.util.format :refer $ hsl
            respo-ui.core :as ui
            respo-ui.css :as css
            respo.core :refer $ defcomp <> div span >> button
            respo.comp.inspect :refer $ comp-inspect
            respo.comp.space :refer $ =<
            app.comp.navigation :refer $ comp-navigation
            app.comp.profile :refer $ comp-profile
            app.comp.login :refer $ comp-login
            respo-message.comp.messages :refer $ comp-messages
            cumulo-reel.comp.reel :refer $ comp-reel
            app.config :refer $ dev?
            app.comp.home :refer $ comp-home
            app.config :as config
            respo.css :refer $ defstyle
    'app.comp.copied $ %{} 'FileEntry
      :defs $ {} $ 'comp-copied
        %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-copied (states value child)
            let
                cursor $ match (get states :cursor)
                  (:some c)
                    decode-map-as c $ List respo.schema/CoordKey
                  (:none)
                    assert-type ([]) (List respo.schema/CoordKey)
                state $ match (get states :data)
                  (:none)
                    {} $ :visible? false
                  (:some raw)
                    match
                      try-decode-map-as raw $ Map Tag Bool
                      (:ok m) m
                      (:err _)
                        {} $ :visible? false
                copy-text! $ js-cast copy! $ Fn String (-> Unit) (:features :js-ffi)
              div
                {}
                  :style $ merge ui/flex $ {} (:position :relative) (:cursor :pointer) (:max-width |100%)
                  :on-click $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn app.schema/UiOp (-> Unit) (:features :io :state)
                      -> Unit
                      :features :io :js-ffi :state
                    copy-text! value
                    d! $ app.schema/LocalOp :states cursor $ {} (:visible? true)
                    js/setTimeout
                      fn ()
                        d! $ app.schema/LocalOp :states cursor $ {} (:visible? false)
                        , &unit
                      , 1200
                    , &unit
                , child $ if
                  .unwrap-or (get state :visible?) false
                  Some $ div
                    {} $ :style $ {} (:position :absolute) (:top 8) (:left 8) (:background-color :black) (:color :white) (:padding "|0 8px") (:font-size 12)
                    <> |Copied
                  , None
          :examples $ []
          :schema $ quote $ Fn respo.schema/States String respo.schema/Element (-> respo.schema/Component) (:features :js-ffi)
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.comp.copied
          :require
            hsl.core :refer $ hsl
            respo-ui.core :as ui
            respo.core :refer $ defcomp list-> >> <> div button textarea span
            respo.comp.space :refer $ =<
            |copy-text-to-clipboard :default copy!
    'app.comp.home $ %{} 'FileEntry
      :defs $ {}
        'AnchorElement $ %{} 'CodeEntry (:doc |)
          :code $ quote $ deftrait AnchorElement (:href 'String) (:download 'String)
            .set-attribute! $ Fn AnchorElement String String $ -> Unit
            .click! $ Fn AnchorElement $ -> Unit
            .remove! $ Fn AnchorElement $ -> Unit
          :examples $ []
          :ffi $ {} (:backend :js) (:kind :external-object) (:target :browser)
            :names $ {} (:click! |click) (:remove! |remove) (:set-attribute! |setAttribute)
          :schema $ quote Trait
        'ClipboardData $ %{} 'CodeEntry (:doc |)
          :code $ quote $ deftrait ClipboardData (:files 'app.comp.upload/FileList)
          :examples $ []
          :ffi $ {} (:backend :js) (:kind :external-object)
          :schema $ quote Trait
        'ClipboardEvent $ %{} 'CodeEntry (:doc |)
          :code $ quote $ deftrait ClipboardEvent (:clipboardData 'app.comp.home/ClipboardData)
          :examples $ []
          :ffi $ {} (:backend :js) (:kind :external-object)
          :schema $ quote Trait
        'DataTransferHost $ %{} 'CodeEntry (:doc |)
          :code $ quote $ deftrait DataTransferHost (:items 'app.comp.home/DataTransferItemListHost)
          :examples $ []
          :ffi $ {} (:backend :js) (:kind :external-object) (:target :browser)
          :schema $ quote Trait
        'DataTransferItemHost $ %{} 'CodeEntry (:doc |)
          :code $ quote $ deftrait DataTransferItemHost
            .get-as-file $ Fn app.comp.home/DataTransferItemHost $ -> (JsNullish app.comp.upload/FileItem)
          :examples $ []
          :ffi $ {} (:backend :js) (:kind :external-object) (:target :browser)
            :names $ {} $ :get-as-file |getAsFile
          :schema $ quote Trait
        'DataTransferItemListHost $ %{} 'CodeEntry (:doc |)
          :code $ quote $ deftrait DataTransferItemListHost (:length 'Number)
            .item $ Fn app.comp.home/DataTransferItemListHost Number $ -> (JsNullish app.comp.home/DataTransferItemHost)
          :examples $ []
          :ffi $ {} (:backend :js) (:kind :external-object) (:target :browser)
          :schema $ quote Trait
        'DragEventHost $ %{} 'CodeEntry (:doc |)
          :code $ quote $ deftrait DragEventHost (:data-transfer 'app.comp.home/DataTransferHost)
            .prevent-default! $ Fn app.comp.home/DragEventHost $ -> Unit
          :examples $ []
          :ffi $ {} (:backend :js) (:kind :external-object) (:target :browser)
            :names $ {} (:data-transfer |dataTransfer) (:prevent-default! |preventDefault)
          :schema $ quote Trait
        'as-snippets $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn as-snippets (value)
            decode-map-as value $ List $ Map Tag app.schema/DataValue
          :examples $ []
          :schema $ quote $ Fn Input
            -> $ List $ Map Tag schema/DataValue
            :generics Input
        'comp-box $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-box (states user)
            let
                cursor $ match (get states :cursor)
                  (:some c)
                    decode-map-as c $ List respo.schema/CoordKey
                  (:none)
                    assert-type ([]) (List respo.schema/CoordKey)
                state $ match (get states :data)
                  (:none)
                    {} $ :content |
                  (:some raw)
                    match
                      try-decode-map-as raw $ Map Tag String
                      (:ok m) m
                      (:err _)
                        {} $ :content |
                content $ .unwrap-or (get state :content) |
                send! $ fn (e d!)
                  fn-type $ Fn respo.schema/RespoEvent
                    Fn schema/UiOp $ -> Unit
                    -> Unit
                    :features :js-ffi
                  when
                    not $ .blank? content
                    d! $ app.schema/RemoteOp :snippet/create $ decode-map-as content 'String
                    d! $ app.schema/LocalOp :states cursor $ assoc state :content |
                  , &unit
                confirm-plugin $ use-confirm-with (>> states :clipboard-confirm)
                  {} $ :text "|Clipboard content detected, would you like to fill it into the input box?"
                  fn (cursor state) (app.schema/LocalOp :states cursor state)
                props $ {} (:value content)
                  :style $ {} (:min-height 120) (:font-family ui/font-code) (:overflow :auto) (:width |100%) (:white-space :pre) (:resize :vertical)
                  :autofocus true
                  :placeholder "|Command Enter to send..."
                  :class-name $ str-spaced css/flex css/textarea schema/box-name
                  :on-input $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn schema/LocalOp $ -> Unit
                      -> Unit
                      :features :js-ffi
                    d! $ app.schema/LocalOp :states cursor $ assoc state :content (respo.core/event-value e)
                    , &unit
                  :on-keydown $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn schema/UiOp $ -> Unit
                      -> Unit
                      :features :js-ffi
                    when
                      and
                        = 13 $ .unwrap-or
                          js-nullish->option $ :keycode e
                          , -1
                        not $ .unwrap-or
                          js-nullish->option $ :shift? e
                          , false
                      .!preventDefault $ :event e
                      send! e d!
                    , &unit
                  :on-paste $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn schema/RemoteOp $ -> Unit
                      -> Unit
                      :features :js-ffi
                    let
                        event $ js-cast (:event e) 'app.comp.home/ClipboardEvent
                        clipboard-data $ js-cast (.-clipboardData event) 'app.comp.home/ClipboardData
                        files $ .-files clipboard-data
                      let
                          file $ .item files 0
                        when (js-present? file)
                          upload-file! file user d! $ fn (_e) &unit
                    , &unit
              []
                respo.schema/RespoListener :name :clipboard-listener :handler $ fn (event d!)
                  fn-type $ Fn Any
                    Fn schema/UiOp (-> Unit) (:features :io :state)
                    -> Unit
                    :features :io :state
                  match (any:downcast event app.schema/ClipboardEvent)
                    (:some clipboard)
                      match clipboard $
                        :clipboard/read text
                        when
                          not $ .blank? text
                          .show-with-text confirm-plugin d!
                            str "|Clipboard content detected, would you like to fill it into the input box?\n" text
                            fn () $ d! $ app.schema/RemoteOp :snippet/create text
                    (:none) &unit
                  , &unit
                div ({}) (textarea props) (respo.comp.space/space-y 8)
                  div
                    {} $ :class-name css/row-parted
                    div
                      {} $ :class-name css/row-middle
                      a
                        {} (:style style/link)
                          :on-click $ fn (e d!)
                            fn-type $ Fn respo.schema/RespoEvent
                              Fn schema/LocalOp $ -> Unit
                              -> Unit
                              :features :js-ffi
                            d! $ app.schema/LocalOp :states cursor $ assoc state :content |
                            , &unit
                        <> |Clear
                    div
                      {} $ :style $ {}
                      a
                        {} (:style style/link)
                          :on-click $ fn (e d!)
                            fn-type $ Fn respo.schema/RespoEvent
                              Fn schema/LocalOp $ -> Unit
                              -> Unit
                              :features :js-ffi
                              :async
                            match
                              calcit.js/js-await $ clipboard-read-text!
                              (:ok text)
                                d! $ app.schema/LocalOp :states cursor $ assoc state :content text
                              (:err error) (js/console.warn |Clipboard-read-skipped error)
                            , &unit
                        <> |Read
                      respo.comp.space/space-x 8
                      button
                        {} (:style style/button)
                          :on-click $ fn (e d!)
                            fn-type $ Fn respo.schema/RespoEvent
                              Fn schema/UiOp $ -> Unit
                              -> Unit
                              :features :js-ffi
                            send! e d!
                            , &unit
                        <> |Send
                  .render confirm-plugin
          :examples $ []
          :schema $ quote $ Fn respo.schema/States (Map Tag schema/DataValue) (-> respo.schema/Component) (:features :io :js-ffi :state)
        'comp-home $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-home (states snippets show-all? user)
            div
              {}
                :class-name $ str-spaced css/column css/expand
                :style $ {} (:padding "|12px 16px 240px 16px") (:overflow :auto)
                  :background-color $ hsl 0 0 97
                :on-dragover $ fn (e d!)
                  fn-type $ Fn respo.schema/RespoEvent
                    Fn schema/RemoteOp $ -> Unit
                    -> Unit
                    :features :js-ffi
                  let
                      event $ js-cast (:event e) 'app.comp.home/DragEventHost
                    .prevent-default! event
                  , &unit
                :on-drop $ fn (e d!)
                  fn-type $ Fn respo.schema/RespoEvent
                    Fn schema/RemoteOp $ -> Unit
                    -> Unit
                    :features :js-ffi
                  let
                      event $ js-cast (:event e) 'app.comp.home/DragEventHost
                      data-transfer $ .-data-transfer event
                      items $ .-items data-transfer
                    .prevent-default! event
                    each
                      range $ .-length items
                      fn (idx)
                        let
                            item? $ .item items idx
                          when (js-present? item?)
                            let
                                file? $ .get-as-file item?
                              when (js-present? file?)
                                match user
                                  (:none) &unit
                                  (:some info)
                                    upload-file! file? info d! $ fn (_e) &unit
                  , &unit
              match user
                (:none) None
                (:some info)
                  Some $ div
                    {} $ :style $ {} (:position :relative)
                    comp-box (>> states :box) info
              respo.comp.space/space-y 8
              list->
                {}
                  :class-name $ str-spaced style-grid-list
                  :style $ {} $ :width |100%
                -> (as-snippets snippets) reverse $ .map $ fn (snippet)
                  let
                      k $ decode-map-as
                        .unwrap-or (get snippet :id) |
                        , 'respo.schema/CoordKey
                    [] k $ comp-snippet (>> states k) k snippet
              if (not show-all?)
                Some $ div
                  {} $ :class-name css/center
                  span $ {} (:class-name style-all-tag) (:inner-text "|Show all")
                    :on-click $ fn (e d!)
                      fn-type $ Fn respo.schema/RespoEvent
                        Fn schema/UiOp (-> Unit) (:features :io :state)
                        -> Unit
                        :features :io :state
                      d! $ app.schema/RemoteOp :session/show-all
                      , &unit
                , None
          :examples $ []
          :schema $ quote $ Fn respo.schema/States
            List $ Map Tag schema/DataValue
            , Bool
              Option $ Map Tag schema/DataValue
              -> respo.schema/Component
              :features :io :js-ffi :state
        'comp-snippet $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-snippet (states k snippet)
            let
                content $ decode-map-as
                  .unwrap-or (get snippet :content) |
                  , 'String
                remove-plugin $ use-confirm-with (>> states :remove)
                  {} $ :text "|Sure to remove?"
                  fn (cursor state) (app.schema/LocalOp :states cursor state)
                some-img $ if
                  match
                    try-decode-map-as
                      .unwrap-or (get snippet :type) :text
                      , 'Tag
                    (:ok t) (= t :file)
                    (:err _) false
                  match
                    try-decode-map-as
                      .unwrap-or (get snippet :url) |
                      , 'String
                    (:ok url)
                      if (img-url? url) (Some url) None
                    (:err _) None
                  , None
              div
                {}
                  :class-name $ str-spaced css/row style-snippet
                  :style $ match some-img
                    (:some url)
                      {} $ :background-image $ str "|url(" url |?imageView2/q/50/2/w/320/h/320 "|)"
                    (:none) ({})
                comp-copied (>> states :copied) content $ pre
                  {} $ :class-name $ str-spaced css/flex style-snippet-content
                  span $ {} (:class-name style-snippet-span) (:inner-text content)
                match some-img
                  (:some url)
                    Some $ a
                      {}
                        :class-name $ str-spaced css/center style-link-mark
                        :style $ {} $ :right 104
                        :on-click $ fn (e d!) (download-image! url) &unit
                      comp-i :download 14 $ hsl 200 80 60
                  (:none) None
                match some-img
                  (:some url)
                    Some $ a
                      {}
                        :class-name $ str-spaced css/center style-link-mark
                        :style $ {} $ :right 72
                        :on-click $ fn (e d!) (copy-to-clipboard url) &unit
                      comp-i :copy 14 $ hsl 200 80 60
                  (:none) None
                if (starts-with? content |http)
                  Some $ a
                    {}
                      :class-name $ str-spaced css/center style-link-mark
                      :style $ {} $ :right 40
                      :on-click $ fn (e d!) (js/window.open content) &unit
                    comp-i :external-link 14 $ hsl 200 80 60
                  , None
                div
                  {}
                    :class-name $ str-spaced css/center style-link-mark style-remove
                    :on-click $ fn (e d!)
                      fn-type $ Fn respo.schema/RespoEvent
                        Fn schema/UiOp (-> Unit) (:features :io :state)
                        -> Unit
                        :features :io :state
                      .show remove-plugin d! $ fn () $ d!
                        app.schema/RemoteOp :snippet/remove-one $ decode-map-as
                          .unwrap-or (get snippet :id) |
                          , 'String
                      , &unit
                  comp-i :trash-2 14 $ hsl 0 80 50
                .render remove-plugin
          :examples $ []
          :schema $ quote $ Fn respo.schema/States respo.schema/CoordKey (Map Tag schema/DataValue) (-> respo.schema/Component) (:features :io :js-ffi :state)
        'copy-to-clipboard $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn copy-to-clipboard (url) (fn-type Async)
            let
                blob $ calcit.js/js-await $ .!blob
                  calcit.js/js-await $ js/fetch url
                object-url $ js/URL.createObjectURL blob
              calcit.js/js-await $ js/navigator.clipboard.write $ calcit.js/js-array
                calcit.js/new js/ClipboardItem $ let
                    obj $ js-object
                  calcit.js/aset obj (.-type blob) blob
                  , obj
              println "|copied blob"
          :examples $ []
          :schema $ quote $ Fn String (-> Unit) (:features :io :js-ffi) (:async)
        'download-image! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn download-image! (url) (fn-type Async)
            let
                url $ decode-map-as url 'String
                blob $ calcit.js/js-await $ .!blob
                  calcit.js/js-await $ js/fetch url
                object-url $ js/URL.createObjectURL blob
                a-el $ js-cast (js/document.createElement |a) 'app.comp.home/AnchorElement
                name $ .unwrap-or
                  last $ split url |/
                  , |download
              calcit.js/set! (.-href a-el) object-url
              calcit.js/set! (.-download a-el) name
              .set-attribute! a-el |download name
              js/console.log name a-el url
              js/document.body.appendChild a-el
              .click! a-el
              .remove! a-el
            , &unit
          :examples $ []
          :schema $ quote $ Fn String (-> Unit) (:features :js-ffi) (:async)
        'img-url? $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn img-url? (url)
            or (ends-with? url |.png) (ends-with? url |.jpg) (ends-with? url |.jpeg) (ends-with? url |.webp)
          :examples $ []
          :schema $ quote $ Fn String (-> Bool)
        'style-all-tag $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstyle style-all-tag
            {} $ |& $ {} (:width 120) (:background-color :white) (:font-family ui/font-fancy) (:text-align :center)
              :border $ str "|1px solid " $ hsl 0 0 90
              :cursor :pointer
          :examples $ []
          :schema $ quote String
        'style-grid-list $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstyle style-grid-list
            {} $ |& $ {} (:display :grid) (:grid-template-columns "|repeat(auto-fit, minmax(360px, 1fr))") (:gap 12)
          :examples $ []
          :schema $ quote String
        'style-link-mark $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstyle style-link-mark
            {}
              |& $ {} (:position :absolute) (:bottom 8) (:width 28) (:height 28) (:cursor :pointer) (:border-radius |20px) (:transition-duration |230ms) (:line-height 1)
                :background-color $ hsl 0 0 100 $ Some 0.9
                :opacity 0.2
                :box-shadow $ str "|1px 1px 4px " $ hsl 0 0 0 (Some 0.3)
              |&:hover $ {} $ :transform "|scale(1.1)"
              (str |. style-snippet "|:hover &")
                {} $ :opacity 1
              "|& i" $ {} (:transition-duration |300ms) (:transform "|scale(1)")
              "|&:active i" $ {} (:transition-duration |0ms) (:transform "|scale(1.2)")
          :examples $ []
          :schema $ quote String
        'style-remove $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstyle style-remove
            {} $ |& $ {} (:right 8)
          :examples $ []
          :schema $ quote String
        'style-snippet $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstyle style-snippet
            {}
              |& $ {} (:margin-bottom 8) (:max-width |100%) (:position :relative) (:background-repeat :no-repeat) (:background-size :contain) (:min-height |160px) (:border-radius |6px) (:background-position :center)
                :background-color $ hsl 0 0 100
                :border $ str "|1px solid " $ hsl 0 0 84
                :transition-duration |240ms
              |&:hover $ {}
                :box-shadow $ str "|1px 1px 6px " $ hsl 0 0 0 (Some 0.4)
                :background-size :cover
          :examples $ []
          :schema $ quote String
        'style-snippet-content $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstyle style-snippet-content
            {} $ |& $ {} (:font-family ui/font-code) (:min-height 80) (:margin 0) (:white-space :pre-wrap) (:word-break :break-all) (:padding 16) (:max-height |50vh) (:max-width |100%) (:overflow :auto) (:line-height |21px) (:height |100%)
          :examples $ []
          :schema $ quote String
        'style-snippet-span $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstyle style-snippet-span
            {}
              |& $ {} (:opacity 0.5) (:transition-duration |240ms)
              (str |. style-snippet "|:hover &")
                {} (:opacity 1)
                  :background-color $ hsl 0 0 100 $ Some 0.9
          :examples $ []
          :schema $ quote String
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.comp.home
          :require
            respo-ui.core :refer $ hsl
            respo-ui.css :as css
            respo.css :refer $ defstyle
            app.schema :as schema
            respo-ui.core :as ui
            respo.core :refer $ defcomp list-> >> button <> span textarea pre div a input
            respo.comp.space :refer $ =<
            app.comp.copied :refer $ comp-copied
            app.style :as style
            feather.core :refer $ comp-i
            app.comp.upload :refer $ upload-file!
            js-ffi.browser :refer $ clipboard-read-text!
            respo-alerts.core :refer $ use-confirm-with
    'app.comp.login $ %{} 'FileEntry
      :defs $ {}
        'comp-login $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-login (states)
            let
                cursor $ match (get states :cursor)
                  (:some c)
                    decode-map-as c $ List respo.schema/CoordKey
                  (:none)
                    assert-type ([]) (List respo.schema/CoordKey)
                state $ match (get states :data)
                  (:none) initial-state
                  (:some raw)
                    match
                      try-decode-map-as raw $ Map Tag String
                      (:ok m) m
                      (:err _) initial-state
              div
                {}
                  :class-name $ str-spaced css/flex css/center
                  :style $ {} $ :padding |80px
                div ({})
                  div
                    {} $ :style $ {}
                    div ({})
                      input $ {} (:placeholder |Username)
                        :value $ .unwrap-or (get state :username) |
                        :class-name css/input
                        :on-input $ fn (e d!)
                          fn-type $ Fn respo.schema/RespoEvent
                            Fn schema/UiOp (-> Unit) (:features :io :state)
                            -> Unit
                            :features :io :js-ffi :state
                          d! $ app.schema/LocalOp :states cursor $ assoc state :username (respo.core/event-value e)
                          , &unit
                    respo.comp.space/space-y 8
                    div ({})
                      input $ {} (:placeholder |Password)
                        :value $ .unwrap-or (get state :password) |
                        :class-name css/input
                        :on-input $ fn (e d!)
                          fn-type $ Fn respo.schema/RespoEvent
                            Fn schema/UiOp (-> Unit) (:features :io :state)
                            -> Unit
                            :features :io :js-ffi :state
                          d! $ app.schema/LocalOp :states cursor $ assoc state :password (respo.core/event-value e)
                          , &unit
                  respo.comp.space/space-y 8
                  div
                    {} $ :style $ {} (:text-align :right)
                    span $ {} (:inner-text "|Sign up") (:class-name css/link)
                      :on-click $ on-submit
                        .unwrap-or (get state :username) |
                        .unwrap-or (get state :password) |
                        , true
                    respo.comp.space/space-x 8
                    span $ {} (:inner-text "|Log in") (:class-name css/link)
                      :on-click $ on-submit
                        .unwrap-or (get state :username) |
                        .unwrap-or (get state :password) |
                        , false
          :examples $ []
          :schema $ quote $ Fn respo.schema/States (-> respo.schema/Component)
        'initial-state $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def initial-state
            {} (:username |) (:password |)
          :examples $ []
          :schema $ quote $ Map Tag String
        'on-submit $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn on-submit (username password signup?)
            fn (e dispatch!)
              fn-type $ Fn respo.schema/RespoEvent
                Fn schema/RemoteOp $ -> Unit
                -> Unit
                :features :js-ffi
              dispatch! $ if signup?
                app.schema/RemoteOp :user/sign-up $ app.schema/Credentials :username username :password password
                app.schema/RemoteOp :user/log-in $ app.schema/Credentials :username username :password password
              storage-set!
                decode-map-as (:storage-key config/site) 'String
                format-cirru-edn $ [] username password
              , &unit
          :examples $ []
          :schema $ quote $ Fn String String Bool
            -> $ Fn respo.schema/RespoEvent
              Fn schema/RemoteOp $ -> Unit
              -> Unit
              :features :js-ffi
            :features :js-ffi
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.comp.login
          :require
            respo.core :refer $ defcomp <> div input button span
            respo.comp.space :refer $ =<
            respo.comp.inspect :refer $ comp-inspect
            respo-ui.core :as ui
            app.schema :as schema
            app.style :as style
            app.config :as config
            respo.css :refer $ defstyle
            respo-ui.css :as css
            js-ffi.browser :refer $ storage-set!
    'app.comp.navigation $ %{} 'FileEntry
      :defs $ {}
        'comp-navigation $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-navigation (states user logged-in? count-members offline?)
            div
              {}
                :class-name $ str-spaced css/row-parted style-nav
                :style $ if offline?
                  {} $ :opacity 0.1
                  {}
              div
                {} (:class-name css/row-middle)
                  :on-click $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn app.schema/UiOp (-> Unit) (:features :io :state)
                      -> Unit
                      :features :io :state
                    d! $ app.schema/RemoteOp :router/change $ decode-map-as
                      {} $ :name :home
                      Map Tag app.schema/DataValue
                    , &unit
                  :style $ {} $ :cursor :pointer
                <> |Copyboard
                respo.comp.space/space-x 12
                comp-file-upload (>> states :upload) user
              div
                {}
                  :style $ {} $ :cursor |pointer
                  :on-click $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn app.schema/UiOp (-> Unit) (:features :io :state)
                      -> Unit
                      :features :io :state
                    d! $ app.schema/RemoteOp :router/change $ decode-map-as
                      {} $ :name :profile
                      Map Tag app.schema/DataValue
                    , &unit
                <> $ if logged-in? |Me |Guest
                respo.comp.space/space-x 8
                <> $ str count-members
          :examples $ []
          :schema $ quote $ Fn respo.schema/States (Map Tag app.schema/DataValue) Bool Number Bool (-> respo.schema/Component)
        'style-nav $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstyle style-nav
            {} $ |& $ {} (:justify-content :space-between) (:padding "|0px 16px") (:font-size 16) (:font-family ui/font-fancy)
              :background-color $ :theme config/site
              :color :white
              :z-index 100
          :examples $ []
          :schema $ quote String
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.comp.navigation
          :require
            hsl.core :refer $ hsl
            respo-ui.core :as ui
            respo-ui.css :as css
            respo.comp.space :refer $ =<
            respo.core :refer $ defcomp >> <> span div
            app.config :as config
            app.comp.upload :refer $ comp-file-upload
            respo.css :refer $ defstyle
    'app.comp.profile $ %{} 'FileEntry
      :defs $ {} $ 'comp-profile
        %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-profile (user members)
            div
              {} $ :style $ merge ui/flex
                {} $ :padding 16
              div
                {} $ :style $ {} (:font-family ui/font-fancy) (:font-size 32) (:font-weight 100)
                <> $ str "|Hello! " $ match
                  try-decode-map-as
                    .unwrap-or (get user :name) |
                    quote String
                  (:ok n) n
                  (:err _) |
              respo.comp.space/space-y 16
              div
                {} $ :style ui/row
                <> |Members:
                respo.comp.space/space-x 8
                list->
                  {} $ :style ui/row
                  map-list-kv members $ fn (k username)
                    [] k $ div
                      {} $ :style $ {} (:padding "|0 8px")
                        :border $ str "|1px solid " $ hsl 0 0 80
                        :border-radius |16px
                        :margin "|0 4px"
                      <> username
              respo.comp.space/space-y 48
              div ({})
                a
                  {}
                    :style $ {} (:font-size 14) (:cursor :pointer)
                      :background-color $ hsl 200 80 80
                      :color :white
                      :padding "|0 8px"
                    :on-click $ fn (e dispatch!)
                      fn-type $ Fn respo.schema/RespoEvent
                        Fn app.schema/UiOp (-> Unit) (:features :io :state)
                        -> Unit
                        :features :io :js-ffi :state
                      dispatch! $ app.schema/RemoteOp :user/log-out
                      storage-remove! $ decode-map-as (:storage-key config/site) 'String
                      , &unit
                  <> "|Log out"
          :examples $ []
          :schema $ quote $ Fn (Map Tag app.schema/DataValue) (Map Number String) (-> respo.schema/Component) (:features :js-ffi)
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.comp.profile
          :require
            respo-ui.core :refer $ hsl
            app.config :as config
            respo-ui.core :as ui
            respo.core :refer $ defcomp list-> <> span div a
            respo.comp.space :refer $ =<
            js-ffi.browser :refer $ storage-remove!
    'app.comp.upload $ %{} 'FileEntry
      :defs $ {}
        'AxiosClient $ %{} 'CodeEntry (:doc |)
          :code $ quote $ deftrait AxiosClient
            :post $ Fn String String Dynamic $ -> Dynamic
            :put $ Fn String Dynamic Dynamic $ -> Dynamic
          :examples $ []
          :ffi $ {} (:backend :js) (:kind :external-object)
          :schema $ quote Trait
        'FileItem $ %{} 'CodeEntry (:doc |)
          :code $ quote $ deftrait FileItem (:name 'String) (:size 'Number)
          :examples $ []
          :ffi $ {} (:backend :js) (:kind :external-object)
          :schema $ quote Trait
        'FileList $ %{} 'CodeEntry (:doc |)
          :code $ quote $ deftrait FileList (:length 'Number)
            .item $ Fn app.comp.upload/FileList Number $ -> (JsNullish app.comp.upload/FileItem)
          :examples $ []
          :ffi $ {} (:backend :js) (:kind :external-object)
          :schema $ quote Trait
        'InputElement $ %{} 'CodeEntry (:doc |)
          :code $ quote $ deftrait InputElement (:files 'app.comp.upload/FileList) (:value 'String)
            .click $ Fn app.comp.upload/InputElement $ -> Unit
          :examples $ []
          :ffi $ {} (:backend :js) (:kind :external-object)
          :schema $ quote Trait
        'InputEvent $ %{} 'CodeEntry (:doc |)
          :code $ quote $ deftrait InputEvent (:target 'app.comp.upload/InputElement)
          :examples $ []
          :ffi $ {} (:backend :js) (:kind :external-object)
          :schema $ quote Trait
        'MimeClient $ %{} 'CodeEntry (:doc |)
          :code $ quote $ deftrait MimeClient
            :getType $ Fn String $ -> String
          :examples $ []
          :ffi $ {} (:backend :js) (:kind :external-object)
          :schema $ quote Trait
        'UploadProgressEvent $ %{} 'CodeEntry (:doc |)
          :code $ quote $ deftrait UploadProgressEvent (:loaded Number)
            :total $ JsNullish Number
          :examples $ []
          :ffi $ {} (:backend :js) (:kind :external-object)
          :schema $ quote Trait
        'comp-file-upload $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-file-upload (states user)
            let
                cursor $ match (get states :cursor)
                  (:some c)
                    decode-map-as c $ List respo.schema/CoordKey
                  (:none)
                    assert-type ([]) (List respo.schema/CoordKey)
                progress $ match (get states :data)
                  (:none) None
                  (:some raw)
                    match
                      try-decode-map-as raw $ Map Tag $ Option Number
                      (:ok m)
                        .unwrap-or (get m :uploading) None
                      (:err _) None
                uploading? $ .some? progress
                up $ .unwrap-or progress 0
              div
                {} $ :class-name css/row-middle
                input $ {} (:type |file) (:id |upload-input) (:class-name style-hidden-input) (:multiple true)
                  :on-input $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn schema/UiOp $ -> Unit
                      -> Unit
                      :features :js-ffi
                    let
                        event $ js-cast (:event e) 'app.comp.upload/InputEvent
                        target $ .-target event
                        files $ .-files target
                      each
                        range $ .-length files
                        fn (idx)
                          let
                              file $ .item files idx
                            when (js-present? file)
                              if
                                < (.-size file) 100000000
                                upload-file! file user d! $ fn (next)
                                  d! $ app.schema/LocalOp :states cursor $ assert-type
                                    {} $ :uploading next
                                    , respo.schema/StateValue
                                  , &unit
                                js/console.warn "|File too large"
                            , &unit
                      calcit.js/set! (.-value target) |
                    , &unit
                a
                  {} (:class-name css/link)
                    :style $ {} $ :color (hsl 200 90 70)
                    :on-click $ fn (e d!)
                      fn-type $ Fn respo.schema/RespoEvent
                        Fn schema/UiOp $ -> Unit
                        -> Unit
                        :features :js-ffi
                      .click $ js-cast (js/document.querySelector |#upload-input) 'app.comp.upload/InputElement
                      , &unit
                  <> |Upload
                if uploading?
                  span
                    {} (:class-name css/font-fancy)
                      :style $ {} (:margin-left 8) (:font-size 12) (:font-style :italic)
                        :color $ hsl 0 0 60
                    <> $ str "|uploading: "
                      .round $ * 100 up
                      , |%
                  span $ {}
          :examples $ []
          :schema $ quote $ Fn respo.schema/States (Map Tag schema/DataValue) (-> respo.schema/Component) (:features :js-ffi)
        'decorate-name $ %{} 'CodeEntry
          :doc "|`paste` event uses default name `image.png` as the file name, need to overwrite that.\n\nalso spaces in filekey causes problems of inline CSS, need to replace that."
          :code $ quote $ defn decorate-name (img-name)
            if (= |image.png img-name)
              str |pasted-
                :iso $ date-now-snapshot
                , |.png
              &str:replace
                &str:replace (&str:replace img-name "| " |-) "|)" |_bo_
                , "|(" |_bc_
          :examples $ []
          :schema $ quote $ Fn String (-> String)
        'style-hidden-input $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstyle style-hidden-input
            {} $ |& $ {} (:display :none)
          :examples $ []
          :schema $ quote String
        'upload-file! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn upload-file! (file user d! mutate!)
            let
                client $ js-cast upload-client 'app.comp.upload/AxiosClient
                calc-md5 $ js-cast load_md5 $ Fn FileItem (-> JsObject) (:features :js-ffi)
                digest $ calcit.js/js-await $ calc-md5 file
                file-key $ str digest |/ $ decorate-name (.-name file)
                res $ calcit.js/js-await $ .!post client |https://cp.topix.im/token
                  format-cirru-edn $ {}
                    :user $ .unwrap-or (get user :name) |
                    :pass $ .unwrap-or (get user :token) |
                    :file-key file-key
                  js-object $ :onUploadProgress $ fn (event)
                    fn-type $ Fn UploadProgressEvent (-> Unit) (:features :js-ffi)
                    let
                        loaded $ .-loaded event
                        raw-total $ .-total event
                      when (js-present? raw-total)
                        let
                            total $ decode-map-as raw-total 'Number
                          when (> total 0)
                            mutate! $ Some $ / loaded total
                    , &unit
                presigned-url $ match
                  edn:parse $ decode-map-as (.-data res) 'String
                  (:ok edn)
                    match
                      try-decode-map-as
                        .unwrap-or
                          get (schema/edn->tag-map edn) :url
                          , |
                        , 'String
                      (:ok url) url
                      (:err _) |
                  (:err _) |
                ret $ calcit.js/js-await $ .!put client presigned-url file
                  js-object $ :headers $ js-object
                    |Content-Type $ .!getType (js-cast mime 'app.comp.upload/MimeClient) file-key
              js/console.log "|Upload result:" ret
              d! $ app.schema/RemoteOp :snippet/create-file
                decode-map-as (str |https://cos-sh.tiye.me/cos-up/ file-key) 'String
                decode-map-as :file 'Tag
              mutate! None
            , &unit
          :examples $ []
          :schema $ quote $ Fn FileItem (Map Tag schema/DataValue)
            Fn schema/RemoteOp $ -> Unit
            Fn (Option Number) (-> Unit) (:features :js-ffi)
            -> Unit
            :features :js-ffi
            :async
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.comp.upload
          :require
            respo-ui.core :refer $ hsl
            respo-ui.css :as css
            respo.css :refer $ defstyle
            app.schema :as schema
            respo-ui.core :as ui
            respo.core :refer $ defcomp list-> >> button <> span textarea pre div a input
            respo.comp.space :refer $ =<
            app.comp.copied :refer $ comp-copied
            app.style :as style
            respo-alerts.core :refer $ use-confirm
            feather.core :refer $ comp-i
            |mime :default mime
            js-ffi.shared :refer $ date-now-snapshot
            |../lib/upload-client.mjs :default upload-client
            |../lib/md5.mjs :refer $ load_md5
    'app.config $ %{} 'FileEntry
      :defs $ {}
        'SiteConfig $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstruct SiteConfig (:port Number) (:http-port Number) (:title String) (:icon String) (:theme String) (:storage-key String) (:storage-file String)
          :examples $ []
          :schema $ quote StructDef
        'dev? $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def dev?
            let
                mode $ .unwrap-or (get-env |mode) |release
              = mode |dev
          :examples $ []
          :schema $ quote Bool
        'site $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def site
            SiteConfig :port 11006 :http-port 11030 :title |Copyboard :icon |http://cdn.tiye.me/logo/copyboard.png :theme |#ECCE32 :storage-key |copyboard :storage-file |storage.cirru
          :examples $ []
          :schema $ quote SiteConfig
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.config
    'app.schema $ %{} 'FileEntry
      :defs $ {}
        'ClipboardEvent $ %{} 'CodeEntry
          :doc "|Local Copyboard event delivered through the shared Respo listener bus."
          :code $ quote $ defenum ClipboardEvent (:clipboard/read String)
          :examples $ []
          :schema $ quote EnumDef
        'ConfigValue $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defunion ConfigValue String Number
          :examples $ []
          :schema $ quote UnionDef
        'ConnectionOp $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defenum ConnectionOp (:session/connect) (:session/disconnect)
          :examples $ []
          :schema $ quote EnumDef
        'Credentials $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstruct Credentials (:username String) (:password String)
          :examples $ []
          :schema $ quote StructDef
        'DataValue $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defunion DataValue Bool Number String Tag (Option app.schema/DataValue) (List app.schema/DataValue) (Map app.schema/DataValue app.schema/DataValue)
          :examples $ []
          :schema $ quote UnionDef
        'LocalOp $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defenum LocalOp
            :states (List respo.schema/CoordKey) respo.schema/StateValue
            :effect/connect
          :examples $ []
          :schema $ quote EnumDef
        'RecordOp $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defunion RecordOp app.schema/RemoteOp app.schema/ConnectionOp
          :examples $ []
          :schema $ quote UnionDef
        'RemoteOp $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defenum RemoteOp (:user/log-in app.schema/Credentials) (:user/sign-up app.schema/Credentials) (:user/log-out) (:session/remove-message String)
            :router/change $ Map Tag app.schema/DataValue
            :snippet/create String
            :snippet/create-file String Tag
            :snippet/remove-one String
            :session/show-all
          :examples $ []
          :schema $ quote EnumDef
        'RemoteWireOp $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defenum RemoteWireOp
            :user/log-in $ List String
            :user/sign-up $ List String
            :user/log-out
            :session/remove-message $ Map Tag String
            :router/change $ Map Tag app.schema/DataValue
            :snippet/create String
            :snippet/create-file String Tag
            :snippet/remove-one String
            :session/show-all
          :examples $ []
          :schema $ quote EnumDef
        'ServerEvent $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defenum ServerEvent (:effect/pong)
            :patch $ List recollect.edn-diff/TwigChange
          :examples $ []
          :schema $ quote EnumDef
        'ServerOp $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defunion ServerOp app.schema/RemoteOp app.schema/ConnectionOp app.schema/ServiceOp
          :examples $ []
          :schema $ quote UnionDef
        'ServiceOp $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defenum ServiceOp (:effect/persist) (:effect/ping) (:reel/reset) (:reel/merge)
          :examples $ []
          :schema $ quote EnumDef
        'UiOp $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defunion UiOp app.schema/LocalOp app.schema/RemoteOp app.schema/ServiceOp
          :examples $ []
          :schema $ quote UnionDef
        'ViewState $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defenum ViewState (:initial) (:offline)
            :ready $ Map Tag app.schema/DataValue
          :examples $ []
          :schema $ quote EnumDef
        'box-name $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def box-name |submit-box
          :examples $ []
          :schema $ quote String
        'configs $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def configs
            {} (:storage-key |workflow-storage) (:port 11006)
          :examples $ []
          :schema $ quote $ Map Tag ConfigValue
        'data-value->twig-key $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn data-value->twig-key (k)
            match k
              (Tag t)
                recollect.edn-diff/TwigKey :tag $ to-string t
              (String s) (recollect.edn-diff/TwigKey :string s)
              (Number n) (recollect.edn-diff/TwigKey :number n)
              _ $ recollect.edn-diff/TwigKey :string $ format-cirru-edn k
          :examples $ []
          :schema $ quote $ Fn DataValue (-> recollect.edn-diff/TwigKey)
        'data-value->twig-val $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn data-value->twig-val (v)
            match v
              (Bool b) (recollect.edn-diff/TwigVal :bool b)
              (Number n) (recollect.edn-diff/TwigVal :number n)
              (String s) (recollect.edn-diff/TwigVal :string s)
              (Tag t)
                recollect.edn-diff/TwigVal :tag $ to-string t
              (Option opt)
                match opt
                  (:none) (recollect.edn-diff/TwigVal :nil)
                  (:some inner) (data-value->twig-val inner)
              (List items)
                recollect.edn-diff/TwigVal :list $ map items data-value->twig-val
              (Map m)
                recollect.edn-diff/TwigVal :map $ map (.to-list m)
                  fn (pair)
                    fn-type $ Fn (Tuple DataValue DataValue) (-> recollect.edn-diff/TwigEntry)
                    recollect.edn-diff/TwigEntry :key
                      data-value->twig-key $ nth pair 0
                      , :val $ data-value->twig-val $ nth pair 1
          :examples $ []
          :schema $ quote $ Fn DataValue (-> recollect.edn-diff/TwigVal)
        'database $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def database
            {}
              :sessions $ {}
              :users $ {}
              :count 0
              :snippets $ []
          :examples $ []
          :schema $ quote $ Map Tag DataValue
        'decode-credentials $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn decode-credentials (raw signup?)
            let
                values $ decode-map-as raw $ List String
              Credentials :username
                if signup?
                  .unwrap-or (.get values 0) |unknown
                  .unwrap $ .get values 0
                , :password $ if signup?
                  .unwrap-or (.get values 1) |unknown
                  .unwrap $ .get values 1
          :examples $ []
          :schema $ quote $ Fn Input Bool (-> Credentials) (:generics Input)
        'decode-server-event $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn decode-server-event (raw)
            match raw
              (:list items)
                if
                  = 1 $ .len items
                  match
                    .unwrap $ .get items 0
                    (:tag kind)
                      if (= kind |effect/pong) (ServerEvent :effect/pong) (raise "|Invalid Copyboard server event")
                    _ $ raise "|Invalid Copyboard server event"
                  if
                    = 2 $ .len items
                    match
                      .unwrap $ .get items 0
                      (:tag kind)
                        if (= kind |patch)
                          match
                            .unwrap $ .get items 1
                            (:list raw-changes)
                              match (recollect.edn-diff/edn->twig-changes raw-changes)
                                (:ok changes) (ServerEvent :patch changes)
                                (:err detail)
                                  raise $ str "|Invalid Copyboard patch: " detail
                            _ $ raise "|Invalid Copyboard server event"
                          raise "|Invalid Copyboard server event"
                      _ $ raise "|Invalid Copyboard server event"
                    raise "|Invalid Copyboard server event"
              _ $ raise "|Invalid Copyboard server event"
          :examples $ []
          :schema $ quote $ Fn EdnValue (-> ServerEvent)
          :tests $ [] $ %{} 'TestEntry (:name |server-wire-restores-local-events)
            :code $ quote $ do
              assert= (ServerEvent :effect/pong)
                decode-server-event $ .unwrap $ edn:parse "|[] :effect/pong"
              let
                  expected $ recollect.edn-diff/TwigChange :replace $ recollect.edn-diff/TwigVal :map
                    [] $ recollect.edn-diff/TwigEntry :key (recollect.edn-diff/TwigKey :tag |logged-in?) :val $ recollect.edn-diff/TwigVal :bool false
                  wire $ .unwrap $ edn:parse
                    recollect.edn-diff/format-patch-frame $ [] expected
                assert=
                  ServerEvent :patch $ [] expected
                  decode-server-event wire
        'decode-server-op $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn decode-server-op (raw)
            if (enum? raw)
              match raw
                (:user/log-in op-data)
                  Some $ app.schema/RemoteOp :user/log-in $ decode-credentials op-data false
                (:user/sign-up op-data)
                  Some $ app.schema/RemoteOp :user/sign-up $ decode-credentials op-data true
                (:user/log-out op-data)
                  Some $ app.schema/RemoteOp :user/log-out
                (:user/log-out)
                  Some $ app.schema/RemoteOp :user/log-out
                (:session/remove-message op-data)
                  if (map? op-data)
                    match (get op-data :id)
                      (:some id)
                        if (string? id)
                          Some $ app.schema/RemoteOp :session/remove-message id
                          , None
                      (:none) None
                    , None
                (:router/change op-data)
                  Some $ app.schema/RemoteOp :router/change $ decode-map-as op-data (Map Tag app.schema/DataValue)
                (:snippet/create op-data)
                  Some $ app.schema/RemoteOp :snippet/create $ decode-map-as op-data 'String
                (:snippet/create-file url kind)
                  Some $ app.schema/RemoteOp :snippet/create-file (decode-map-as url 'String) (decode-map-as kind 'Tag)
                (:snippet/remove-one op-data)
                  Some $ app.schema/RemoteOp :snippet/remove-one $ decode-map-as op-data 'String
                (:session/show-all op-data)
                  Some $ app.schema/RemoteOp :session/show-all
                (:session/show-all)
                  Some $ app.schema/RemoteOp :session/show-all
                (:effect/persist)
                  Some $ app.schema/ServiceOp :effect/persist
                (:effect/ping)
                  Some $ app.schema/ServiceOp :effect/ping
                (:reel/reset)
                  Some $ app.schema/ServiceOp :reel/reset
                (:reel/merge)
                  Some $ app.schema/ServiceOp :reel/merge
                (:session/connect)
                  Some $ app.schema/ConnectionOp :session/connect
                (:session/disconnect)
                  Some $ app.schema/ConnectionOp :session/disconnect
                _ None
              , None
          :examples $ []
          :schema $ quote $ Fn Input
            -> $ Option ServerOp
            :generics Input
            :open :decode
        'edn->data-value $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn edn->data-value (v)
            match v
              (:nil) None
              (:bool b) b
              (:number n) n
              (:string s) s
              (:tag t) (to-tag t)
              (:symbol s) s
              (:list items) (map items edn->data-value)
              (:set items)
                map (.to-list items) edn->data-value
              (:map entries)
                let
                    init $ assert-type ({}) (Map DataValue DataValue)
                  foldl (.to-list entries) init $ fn (acc pair)
                    fn-type $ Fn (Map DataValue DataValue) (Tuple EdnValue EdnValue)
                      -> $ Map DataValue DataValue
                    assoc acc
                      edn->data-value $ nth pair 0
                      edn->data-value $ nth pair 1
          :examples $ []
          :schema $ quote $ Fn EdnValue (-> DataValue)
        'edn->tag-map $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn edn->tag-map (v)
            match v
              (:map entries)
                let
                    init $ assert-type ({}) (Map Tag DataValue)
                  foldl (.to-list entries) init $ fn (acc pair)
                    fn-type $ Fn (Map Tag DataValue) (Tuple EdnValue EdnValue)
                      -> $ Map Tag DataValue
                    match (nth pair 0)
                      (:tag t)
                        assoc acc (to-tag t)
                          edn->data-value $ nth pair 1
                      _ acc
              _ $ assert-type ({}) (Map Tag DataValue)
          :examples $ []
          :schema $ quote $ Fn EdnValue
            -> $ Map Tag DataValue
        'notification $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def notification
            {} (:id None) (:kind None) (:text None)
          :examples $ []
          :schema $ quote $ Map Tag (Option String)
        'parse-server-op $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn parse-server-op (raw)
            let
                trimmed $ trim raw
                normalized $ cond
                    starts-with? trimmed "|:: "
                    str "|[] " $ .slice trimmed 3
                  (starts-with? trimmed "|[] ") trimmed
                  true |
              if (empty? normalized) None $ match (edn:parse normalized)
                (:err _) None
                (:ok value)
                  match value
                    (:list items)
                      if (empty? items) None $ let
                          head $ .unwrap $ .get items 0
                          len $ .len items
                          op-name $ match head
                            (:symbol s) (Some s)
                            (:tag s) (Some s)
                            _ None
                        match op-name
                          (:none) None
                          (:some name)
                            case name
                              |user/log-in $ if (= 2 len)
                                match
                                  .unwrap $ .get items 1
                                  (:list creds)
                                    if
                                      = 2 $ .len creds
                                      match
                                        .unwrap $ .get creds 0
                                        (:string u)
                                          match
                                            .unwrap $ .get creds 1
                                            (:string p)
                                              Some $ app.schema/RemoteOp :user/log-in $ Credentials :username u :password p
                                            _ None
                                        _ None
                                      , None
                                  _ None
                                , None
                              |user/sign-up $ if (= 2 len)
                                match
                                  .unwrap $ .get items 1
                                  (:list creds)
                                    if
                                      = 2 $ .len creds
                                      match
                                        .unwrap $ .get creds 0
                                        (:string u)
                                          match
                                            .unwrap $ .get creds 1
                                            (:string p)
                                              Some $ app.schema/RemoteOp :user/sign-up $ Credentials :username u :password p
                                            _ None
                                        _ None
                                      , None
                                  _ None
                                , None
                              |user/log-out $ Some $ app.schema/RemoteOp :user/log-out
                              |session/remove-message $ if (= 2 len)
                                match
                                  .unwrap $ .get items 1
                                  (:map m)
                                    match
                                      get m $ EdnValue :tag |id
                                      (:some v)
                                        match v
                                          (:string id)
                                            Some $ app.schema/RemoteOp :session/remove-message id
                                          _ None
                                      (:none) None
                                  (:string id)
                                    Some $ app.schema/RemoteOp :session/remove-message id
                                  _ None
                                , None
                              |router/change $ if (= 2 len)
                                Some $ app.schema/RemoteOp :router/change $ edn->tag-map
                                  .unwrap $ .get items 1
                                , None
                              |snippet/create $ if (= 2 len)
                                match
                                  .unwrap $ .get items 1
                                  (:string s)
                                    Some $ app.schema/RemoteOp :snippet/create s
                                  _ None
                                , None
                              |snippet/create-file $ if (= 3 len)
                                match
                                  .unwrap $ .get items 1
                                  (:string url)
                                    match
                                      .unwrap $ .get items 2
                                      (:tag kind)
                                        Some $ app.schema/RemoteOp :snippet/create-file url $ to-tag kind
                                      _ None
                                  _ None
                                , None
                              |snippet/remove-one $ if (= 2 len)
                                match
                                  .unwrap $ .get items 1
                                  (:string id)
                                    Some $ app.schema/RemoteOp :snippet/remove-one id
                                  _ None
                                , None
                              |session/show-all $ Some $ app.schema/RemoteOp :session/show-all
                              |effect/persist $ Some $ app.schema/ServiceOp :effect/persist
                              |effect/ping $ Some $ app.schema/ServiceOp :effect/ping
                              |reel/reset $ Some $ app.schema/ServiceOp :reel/reset
                              |reel/merge $ Some $ app.schema/ServiceOp :reel/merge
                              |session/connect $ Some $ app.schema/ConnectionOp :session/connect
                              |session/disconnect $ Some $ app.schema/ConnectionOp :session/disconnect
                              name None
                    _ None
          :examples $ []
          :schema $ quote $ Fn String
            -> $ Option ServerOp
        'remote-op-to-wire $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn remote-op-to-wire (op)
            match op
              (:user/log-in credentials)
                RemoteWireOp :user/log-in $ [] (:username credentials) (:password credentials)
              (:user/sign-up credentials)
                RemoteWireOp :user/sign-up $ [] (:username credentials) (:password credentials)
              (:user/log-out) (RemoteWireOp :user/log-out)
              (:session/remove-message id)
                RemoteWireOp :session/remove-message $ {} $ :id id
              (:router/change value) (RemoteWireOp :router/change value)
              (:snippet/create value) (RemoteWireOp :snippet/create value)
              (:snippet/create-file value other) (RemoteWireOp :snippet/create-file value other)
              (:snippet/remove-one value) (RemoteWireOp :snippet/remove-one value)
              (:session/show-all) (RemoteWireOp :session/show-all)
          :examples $ []
          :schema $ quote $ Fn RemoteOp (-> RemoteWireOp)
        'router $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def router
            {} (:name None) (:title None)
              :data $ {}
              :router None
          :examples $ []
          :schema $ quote $ Map Tag DataValue
        'service-op-to-wire $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn service-op-to-wire (op)
            match op
              (:effect/ping) (ServiceOp :effect/ping)
              (:effect/persist) (ServiceOp :effect/persist)
              (:reel/reset) (ServiceOp :reel/reset)
              (:reel/merge) (ServiceOp :reel/merge)
          :examples $ []
          :schema $ quote $ Fn ServiceOp (-> ServiceOp)
        'session $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def session
            {} (:user-id None) (:id None) (:nickname None)
              :router $ {} (:name :home) (:data None) (:router None)
              :messages $ {}
              :show-all? false
          :examples $ []
          :schema $ quote $ Map Tag DataValue
        'snippet $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def snippet
            {} (:id None) (:content |) (:time 0) (:author-id None) (:type :text)
          :examples $ []
          :schema $ quote $ Map Tag DataValue
        'twig-key->data-value $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn twig-key->data-value (k)
            match k
              (:tag t) (to-tag t)
              (:string s) s
              (:number n) n
          :examples $ []
          :schema $ quote $ Fn recollect.edn-diff/TwigKey (-> DataValue)
        'twig-val->data-value $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn twig-val->data-value (v)
            match v
              (:nil) None
              (:bool b) b
              (:number n) n
              (:string s) s
              (:tag t) (to-tag t)
              (:list items) (map items twig-val->data-value)
              (:map entries)
                let
                    init $ assert-type ({}) (Map DataValue DataValue)
                  foldl entries init $ fn (acc entry)
                    fn-type $ Fn (Map DataValue DataValue) recollect.edn-diff/TwigEntry $ -> (Map DataValue DataValue)
                    assoc acc
                      twig-key->data-value $ :key entry
                      twig-val->data-value $ :val entry
          :examples $ []
          :schema $ quote $ Fn recollect.edn-diff/TwigVal (-> DataValue)
        'twig-val->tag-map $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn twig-val->tag-map (v)
            match v
              (:map entries)
                let
                    init $ assert-type ({}) (Map Tag DataValue)
                  foldl entries init $ fn (acc entry)
                    fn-type $ Fn (Map Tag DataValue) recollect.edn-diff/TwigEntry $ -> (Map Tag DataValue)
                    match (:key entry)
                      (:tag t)
                        assoc acc (to-tag t)
                          twig-val->data-value $ :val entry
                      _ acc
              _ $ assert-type ({}) (Map Tag DataValue)
          :examples $ []
          :schema $ quote $ Fn recollect.edn-diff/TwigVal
            -> $ Map Tag DataValue
        'update-session $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn update-session (db sid f)
            let
                sessions $ decode-map-as
                  .unwrap-or (get db :sessions) ({})
                  Map Number $ Map Tag app.schema/DataValue
                current $ .unwrap-or (get sessions sid) ({})
                next-session $ f current
              assoc db :sessions $ assoc sessions sid next-session
          :examples $ []
          :schema $ quote $ Fn (Map Tag DataValue) Number
            Fn (Map Tag DataValue)
              -> $ Map Tag DataValue
            -> $ Map Tag DataValue
        'user $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def user
            {} (:name None) (:id None) (:nickname None) (:avatar None) (:password None) (:token None)
          :examples $ []
          :schema $ quote $ Map Tag (Option String)
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.schema
    'app.server $ %{} 'FileEntry
      :defs $ {}
        '*client-caches $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defref *client-caches ({})
          :examples $ []
          :schema $ quote $ Ref (Map Number recollect.edn-diff/TwigVal)
        '*initial-db $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defref *initial-db
            if
              path-exists? $ dbg storage-file
              do (println "|Found local EDN data")
                merge schema/database $ match
                  edn:parse $ read-file storage-file
                  (:ok edn) (schema/edn->tag-map edn)
                  (:err detail)
                    raise $ str "|Failed to parse storage.cirru: " detail
              do (println "|Found no data") schema/database
          :examples $ []
          :schema $ quote $ Ref (Map Tag schema/DataValue)
        '*reader-reel $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defref *reader-reel @*reel
          :examples $ []
          :schema $ quote $ Ref
            cumulo-reel.core/ReelState $ Map Tag schema/DataValue
        '*reel $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defref *reel
            cumulo-reel.core/ReelState :base @*initial-db :db @*initial-db :records ([]) :merged? false
          :examples $ []
          :schema $ quote $ Ref
            cumulo-reel.core/ReelState $ Map Tag schema/DataValue
        'HttpResponseField $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defunion HttpResponseField Number String (Map Tag String)
          :examples $ []
          :schema $ quote UnionDef
        'as-list $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn as-list (value)
            decode-map-as value $ List $ Map Tag app.schema/DataValue
          :examples $ []
          :schema $ quote $ Fn Input
            -> $ List $ Map Tag schema/DataValue
            :generics Input
        'dispatch! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn dispatch! (op sid)
            let
                op-id $ to-string $ generate-id!
                op-time $ get-timestamp $ get-time!
              if config/dev? $ println |Dispatch!
                match op
                  (app.schema/RemoteOp action) (nth action 0)
                  (app.schema/ConnectionOp action) (nth action 0)
                  (app.schema/ServiceOp action) (nth action 0)
                , sid
              match op
                (app.schema/ServiceOp control)
                  match control
                    (:effect/persist) (persist-db!)
                    (:effect/ping) (wss-send! sid "|[] :effect/pong")
                    (:reel/reset)
                      reset! *reel $ struct-with @*reel
                        :db $ :base @*reel
                        :records $ []
                    (:reel/merge)
                      reset! *reel $ struct-with @*reel
                        :base $ :db @*reel
                        :records $ []
                        :merged? true
                (app.schema/RemoteOp action)
                  reset! *reel $ reel-reducer @*reel updater action sid op-id op-time config/dev?
                (app.schema/ConnectionOp action)
                  reset! *reel $ reel-reducer @*reel updater action sid op-id op-time config/dev?
              , &unit
          :examples $ []
          :schema $ quote $ Fn schema/ServerOp Number (-> Unit) (:features :io :state)
        'get-backup-path! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn get-backup-path! ()
            let
                now $ extract-time $ get-time!
              join-path $ [] calcit-dirname |backups
                str $ .unwrap-or (get now :month) 0
                str
                  .unwrap-or (get now :day) 0
                  , |-snapshot.cirru
          :examples $ []
          :schema $ quote $ Fn (-> String)
        'main! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn main! ()
            println "|Running mode:" $ if config/dev? |dev |release
            let
                p? $ get-env |port
                port $ decode-map-as
                  if (.some? p?)
                    match
                      parse-float $ .unwrap-or p? |0
                      (:ok value) value
                      (:err source)
                        raise $ str "|Invalid port: " source
                    :port config/site
                  , 'Number
              run-server! port
              println $ str "|Server started on port:" port
            ; "|init it before doing multi-threading"
            identity @*reader-reel
            set-interval! 200 $ fn () $ render-loop!
            set-interval! 600000 $ fn () $ persist-db!
            on-control-c on-exit!
            , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'on-exit! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn on-exit! () (persist-db!) (; println "|exit code is...") (quit! 0)
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'on-request! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn on-request! (req)
            let
                reel @*reel
                db $ :db reel
                empty-snippets $ []
                snippets $ ->
                  as-list $ .unwrap-or (get db :snippets) empty-snippets
                  take-last 12
                  , with-cpu-time
              {} (:code 200)
                :headers $ {} (:content-type |text/cirru-edn) (:Access-Control-Allow-Origin |*)
                :body $ format-cirru-edn $ {} (:snippets-list snippets)
          :examples $ []
          :schema $ quote $ Fn (Map Tag Dynamic)
            -> $ Map Tag HttpResponseField
            :features :io :state
            :open :host
        'persist-db! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn persist-db! ()
            let
                reel @*reel
                file-content $ format-cirru-edn $ assoc (:db reel) :sessions ({})
                storage-path storage-file
                backup-path $ get-backup-path!
              check-write-file! storage-path file-content
              check-write-file! backup-path file-content
            , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :state)
        'reload! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn reload! () (println |Code_updated)
            if (not config/dev?) (raise |reloading_only_happens_in_dev_mode)
            reset! *reader-reel $ deref *reel
            sync-clients! $ deref *reader-reel
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'render-loop! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn render-loop! ()
            when
              not $ identical? @*reader-reel @*reel
              reset! *reader-reel @*reel
              sync-clients! @*reader-reel
            , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'run-server! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn run-server! (port)
            wss-serve! (&{} :port port)
              fn (data)
                fn-type $ Fn wss.core/WssEvent $ -> Unit
                match data
                  (:connect sid)
                    do
                      dispatch! (app.schema/ConnectionOp :session/connect) sid
                      println "|New client."
                  (:message sid msg)
                    match (schema/parse-server-op msg)
                      (:some op) (dispatch! op sid)
                      (:none) (eprintln "|Invalid Copyboard wire operation")
                  (:disconnect sid)
                    do (println "|Client closed!")
                      dispatch! (app.schema/ConnectionOp :session/disconnect) sid
                  _ $ println "|unknown data:" data
                , &unit
            http.core/serve-http!
              Some $ decode-map-as
                {}
                  :port $ :http-port config/site
                  :host |0.0.0.0
                Map Tag http.core/ServerOptionValue
              fn (req)
                fn-type $ Fn (Map Tag Dynamic)
                  -> $ Map Tag HttpResponseField
                  :open :host
                on-request! req
          :examples $ []
          :schema $ quote $ Fn Number (-> FfiTask) (:features :io :state)
        'storage-file $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def storage-file
            if (empty? calcit-dirname)
              str calcit-dirname $ :storage-file config/site
              str calcit-dirname |/ $ :storage-file config/site
          :examples $ []
          :schema $ quote String
        'sync-clients! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn sync-clients! (reel)
            wss-each! $ fn (sid)
              let
                  reel-state reel
                  db $ :db reel-state
                  reel-length $ .len $ :records reel-state
                  session $ match (get db :sessions)
                    (:none) ({})
                    (:some raw-sessions)
                      match
                        try-decode-map-as raw-sessions $ Map Number $ Map Tag app.schema/DataValue
                        (:ok sessions)
                          .unwrap-or (get sessions sid) ({})
                        (:err _) ({})
                  old-store $ get (deref *client-caches) sid
                  new-store $ twig-container db session reel-length
                  next-twig $ schema/data-value->twig-val new-store
                  frame? $ diff-client-twig old-store next-twig
                match frame?
                  (:some frame)
                    do (wss-send! sid frame) (swap! *client-caches assoc sid next-twig)
                  (:none) &unit
              , &unit
          :examples $ []
          :schema $ quote $ Fn
            cumulo-reel.core/ReelState $ Map Tag schema/DataValue
            -> Unit
            :features :io :state
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.server
          :require (app.schema :as schema)
            app.updater :refer $ updater
            cumulo-reel.core :refer $ reel-reducer
            app.config :as config
            app.twig.container :refer $ twig-container
            wss.core :refer $ wss-serve! wss-send! wss-each!
            app.$meta :refer $ calcit-dirname
            calcit.std.fs :refer $ path-exists? check-write-file!
            calcit.std.time :refer $ set-interval!
            calcit.std.date :refer $ extract-time get-timestamp get-time!
            calcit.std.path :refer $ join-path
            recollect.edn-diff :refer $ diff-client-twig
    'app.style $ %{} 'FileEntry
      :defs $ {}
        'button $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def button
            merge ui/button $ {} $ :background-color :white
          :examples $ []
          :schema $ quote $ Map Tag respo-ui.schema/StyleValue
        'link $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def link
            {} (:text-decoration :underline) (:cursor :pointer)
              :color $ hsl 240 80 80
              :font-family ui/font-fancy
          :examples $ []
          :schema $ quote $ Map Tag respo-ui.schema/StyleValue
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.style
          :require
            respo-ui.core :refer $ hsl
            respo-ui.core :as ui
    'app.twig.container $ %{} 'FileEntry
      :defs $ {}
        'as-tag-map $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn as-tag-map (value)
            decode-map-as value $ Map Tag app.schema/DataValue
          :examples $ []
          :schema $ quote $ Fn Input
            -> $ Map Tag app.schema/DataValue
            :generics Input
        'session-user-id $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn session-user-id (session)
            match (get session :user-id)
              (:none) None
              (:some raw)
                match (try-decode-map-as raw 'String)
                  (:ok id) (Some id)
                  (:err _) None
          :examples $ []
          :schema $ quote $ Fn (Map Tag V)
            -> $ Option String
            :generics V
            :open :decode
        'twig-container $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn twig-container (db session reel-length)
            let
                user-id $ session-user-id session
                logged-in? $ .some? user-id
                router $ as-tag-map $ .unwrap-or (get session :router) ({})
                sessions $ decode-map-as
                  .unwrap-or (get db :sessions) ({})
                  Map Number $ Map Tag app.schema/DataValue
                users $ decode-map-as
                  .unwrap-or (get db :users) ({})
                  Map String $ Map Tag app.schema/DataValue
                show-all? $ decode-map-as
                  .unwrap-or (get session :show-all?) false
                  , 'Bool
                all-snippets $ decode-map-as
                  .unwrap-or (get db :snippets) ([])
                  List $ Map Tag app.schema/DataValue
                base-data $ assert-type
                  {} (:logged-in? logged-in?) (:session session)
                    :count $ decode-map-as
                      .unwrap-or (get db :count) 0
                      , 'Number
                    :reel-length reel-length
                  Map Tag app.schema/DataValue
                snippets $ if show-all? all-snippets $ with-cpu-time (take-last all-snippets 12)
                router-name $ match
                  try-decode-map-as
                    .unwrap-or (get router :name) :unknown
                    , 'Tag
                  (:ok tag) tag
                  (:err _) :unknown
              merge base-data $ if logged-in?
                assert-type
                  {}
                    :user $ twig-user $ .unwrap-or
                      get users $ .unwrap user-id
                      {}
                    :router $ assoc router :data $ if (= router-name :profile) (twig-members sessions users) ({})
                    :count $ .len sessions
                    :color $ rand-hex-color!
                    :snippets snippets
                    :show-all? show-all?
                  Map Tag app.schema/DataValue
                {}
          :examples $ []
          :schema $ quote $ Fn (Map Tag app.schema/DataValue) (Map Tag app.schema/DataValue) Number
            -> $ Map Tag app.schema/DataValue
            :features :io :js-ffi
        'twig-members $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn twig-members (sessions users)
            filter-map-kv sessions $ fn (k session)
              MapEntryDecision :keep k $ match (session-user-id session)
                (:none) |unknown
                (:some id)
                  match (get users id)
                    (:none) |unknown
                    (:some user)
                      match (get user :name)
                        (:none) |unknown
                        (:some raw) (decode-map-as raw String)
          :examples $ []
          :schema $ quote $ Fn
            Map Number $ Map Tag SessionValue
            Map String $ Map Tag UserValue
            -> $ Map Number String
            :generics SessionValue UserValue
          :tests $ [] $ %{} 'TestEntry (:name |members-preserve-unknown-and-names)
            :code $ quote $ let
                sessions $ decode-map-as
                  match
                    edn:parse "|{} (1 $ {} $ :user-id nil) (2 $ {} $ :user-id |u1) (3 $ {} $ :user-id |u2)"
                    (:ok v) v
                    (:err e) (raise e)
                  Map Number $ Map Tag Dynamic
                users $ decode-map-as
                  {}
                    |u1 $ {} $ :name |Alice
                    |u2 $ {}
                  Map String $ Map Tag Dynamic
              assert=
                {} (1 |unknown) (2 |Alice) (3 |unknown)
                twig-members sessions users
            :tags $ #{} :unit
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.twig.container
          :require
            app.twig.user :refer $ twig-user
            calcit.std.rand :refer $ rand-hex-color!
    'app.twig.user $ %{} 'FileEntry
      :defs $ {} $ 'twig-user
        %{} 'CodeEntry (:doc |)
          :code $ quote $ defn twig-user (user) (dissoc user :password)
          :examples $ []
          :schema $ quote $ Fn (Map Tag V)
            -> $ Map Tag V
            :generics V
          :tests $ [] $ %{} 'TestEntry (:name |strips-password-preserves-fields)
            :code $ quote $ let
                user $ {} (:name |Alice) (:password |secret) (:role |editor)
                view $ twig-user user
              assert-type view $ Map Tag String
              assert=
                {} (:name |Alice) (:role |editor)
                , view
              assert= false $ .contains-key? view :password
            :tags $ #{} :unit
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.twig.user (:require)
    'app.updater $ %{} 'FileEntry
      :defs $ {} $ 'updater
        %{} 'CodeEntry (:doc |)
          :code $ quote $ defn updater (db op sid op-id op-time)
            match op
              (app.schema/ConnectionOp event)
                match event
                  (:session/connect) (session/connect db sid op-id op-time)
                  (:session/disconnect) (session/disconnect db sid op-id op-time)
              (app.schema/RemoteOp action)
                match action
                  (:user/log-in op-data) (user/log-in db op-data sid op-id op-time)
                  (:user/sign-up op-data) (user/sign-up db op-data sid op-id op-time)
                  (:user/log-out) (user/log-out db sid)
                  (:session/remove-message op-data) (session/remove-message db op-data sid op-id op-time)
                  (:router/change op-data) (router/change db op-data sid op-id op-time)
                  (:snippet/create op-data) (snippet/create db op-data sid op-id op-time)
                  (:snippet/create-file url kind) (snippet/create-file db url kind sid op-id op-time)
                  (:snippet/remove-one op-data) (snippet/remove-one db op-data sid op-id op-time)
                  (:session/show-all) (session/show-all db sid)
          :examples $ []
          :schema $ quote $ Fn (Map Tag app.schema/DataValue) app.schema/RecordOp Number String Number
            -> $ Map Tag app.schema/DataValue
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.updater
          :require (app.updater.session :as session) (app.updater.user :as user) (app.updater.router :as router) (app.updater.snippet :as snippet)
    'app.updater.router $ %{} 'FileEntry
      :defs $ {} $ 'change
        %{} 'CodeEntry (:doc |)
          :code $ quote $ defn change (db op-data session-id op-id op-time)
            app.schema/update-session db session-id $ fn (session)
              fn-type $ Fn (Map Tag app.schema/DataValue)
                -> $ Map Tag app.schema/DataValue
              assoc session :router op-data
          :examples $ []
          :schema $ quote $ Fn (Map Tag app.schema/DataValue) (Map Tag app.schema/DataValue) Number String Number
            -> $ Map Tag app.schema/DataValue
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.updater.router
    'app.updater.session $ %{} 'FileEntry
      :defs $ {}
        'connect $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn connect (db session-id op-id op-time)
            app.schema/update-session db session-id $ fn (_current)
              fn-type $ Fn (Map Tag schema/DataValue)
                -> $ Map Tag schema/DataValue
              merge schema/session $ assert-type
                {} $ :id session-id
                Map Tag schema/DataValue
          :examples $ []
          :schema $ quote $ Fn (Map Tag schema/DataValue) Number String Number
            -> $ Map Tag schema/DataValue
        'disconnect $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn disconnect (db session-id op-id op-time)
            let
                sessions $ decode-map-as
                  .unwrap-or (get db :sessions) ({})
                  Map Number $ Map Tag app.schema/DataValue
              assoc db :sessions $ dissoc sessions session-id
          :examples $ []
          :schema $ quote $ Fn (Map Tag schema/DataValue) Number String Number
            -> $ Map Tag schema/DataValue
        'remove-message $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn remove-message (db message-id sid op-id op-time)
            app.schema/update-session db sid $ fn (session)
              fn-type $ Fn (Map Tag schema/DataValue)
                -> $ Map Tag schema/DataValue
              let
                  messages $ decode-map-as
                    .unwrap-or (get session :messages) ({})
                    Map String app.schema/DataValue
                assoc session :messages $ .dissoc messages message-id
          :examples $ []
          :schema $ quote $ Fn (Map Tag schema/DataValue) String Number String Number
            -> $ Map Tag schema/DataValue
          :tests $ [] $ %{} 'TestEntry (:name |legacy-wire-id-removes-only-target)
            :code $ quote $ let
                id |toast-1
                message $ {} (:id id) (:text |dismissed)
                wire $ :: :session/remove-message $ assoc message :other |legacy
                db $ {} $ :sessions
                  {} $ 1 $ {}
                    :messages $ {} (id message)
                      |toast-2 $ {} $ :id |toast-2
                next $ match (app.schema/decode-server-op wire)
                  (:some op)
                    match op
                      (app.schema/RemoteOp action)
                        match action
                          (:session/remove-message message-id) (remove-message db message-id 1 |operation 0)
                          _ $ raise "|Expected a remove-message operation"
                      _ $ raise "|Expected a remote operation"
                  (:none) (raise "|Expected a valid message id")
                messages $ match (get next :sessions)
                  (:some raw-sessions)
                    match
                      try-decode-map-as raw-sessions $ Map Number $ Map Tag app.schema/DataValue
                      (:ok sessions)
                        match (get sessions 1)
                          (:some session) (get session :messages)
                          (:none) None
                      (:err _) None
                  (:none) None
              assert=
                Some $ {} $ |toast-2
                  {} $ :id |toast-2
                , messages
              assert= None $ app.schema/decode-server-op $ :: :session/remove-message
                {} $ :id 42
              assert=
                :: :session/remove-message $ {} $ :id id
                app.schema/remote-op-to-wire $ app.schema/RemoteOp :session/remove-message id
        'show-all $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn show-all (db sid)
            app.schema/update-session db sid $ fn (session)
              fn-type $ Fn (Map Tag schema/DataValue)
                -> $ Map Tag schema/DataValue
              assoc session :show-all? true
          :examples $ []
          :schema $ quote $ Fn (Map Tag schema/DataValue) Number
            -> $ Map Tag schema/DataValue
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.updater.session
          :require $ app.schema :as schema
    'app.updater.snippet $ %{} 'FileEntry
      :defs $ {}
        'as-snippets $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn as-snippets (value)
            decode-map-as value $ List $ Map Tag app.schema/DataValue
          :examples $ []
          :schema $ quote $ Fn Input
            -> $ List $ Map Tag schema/DataValue
            :generics Input
        'create $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn create (db op-data sid op-id op-time)
            let
                ss $ as-snippets $ .unwrap-or (get db :snippets) ([])
                item $ merge schema/snippet $ assert-type
                  {} (:id op-id) (:content op-data) (:time op-time)
                  Map Tag schema/DataValue
              assoc db :snippets $ conj ss item
          :examples $ []
          :schema $ quote $ Fn (Map Tag schema/DataValue) String Number String Number
            -> $ Map Tag schema/DataValue
        'create-file $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn create-file (db url kind sid op-id op-time)
            let
                ss $ as-snippets $ .unwrap-or (get db :snippets) ([])
                item $ merge schema/snippet $ assert-type
                  {} (:id op-id) (:content url) (:time op-time) (:type kind) (:url url)
                  Map Tag schema/DataValue
              assoc db :snippets $ conj ss item
          :examples $ []
          :schema $ quote $ Fn (Map Tag schema/DataValue) String Tag Number String Number
            -> $ Map Tag schema/DataValue
        'remove-one $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn remove-one (db snippet-id sid op-id op-time)
            update db :snippets $ fn (snippets)
              filter-not (as-snippets snippets)
                fn (s)
                  = (Some snippet-id) (get s :id)
          :examples $ []
          :schema $ quote $ Fn (Map Tag schema/DataValue) String Number String Number
            -> $ Map Tag schema/DataValue
          :tests $ [] $ %{} 'TestEntry (:name |remove-matching-id)
            :code $ quote $ assert=
              [] $ {} $ :id |keep
              .unwrap $ get
                remove-one
                  {} $ :snippets $ []
                    {} $ :id |drop
                    {} $ :id |keep
                  , |drop 1 |op 0
                , :snippets
            :tags $ #{} :unit
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.updater.snippet
          :require $ app.schema :as schema
    'app.updater.user $ %{} 'FileEntry
      :defs $ {}
        'as-map $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn as-map (value)
            decode-map-as value $ Map Tag app.schema/DataValue
          :examples $ []
          :schema $ quote $ Fn Input
            -> $ Map Tag app.schema/DataValue
            :generics Input
        'as-users $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn as-users (value)
            decode-map-as value $ Map app.schema/DataValue $ Map Tag app.schema/DataValue
          :examples $ []
          :schema $ quote $ Fn Input
            -> $ Map app.schema/DataValue $ Map Tag app.schema/DataValue
            :generics Input
        'log-in $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn log-in (db op-data sid op-id op-time)
            let
                username $ :username op-data
                password $ :password op-data
                maybe-user $ find
                  map
                    map-entries $ as-users $ .unwrap-or (get db :users) ({})
                    fn (entry) (:value entry)
                  fn (user)
                    match
                      try-decode-map-as
                        .unwrap-or (get user :name) |unknown
                        , String
                      (:ok name) (= username name)
                      (:err _) false
              app.schema/update-session db sid $ fn (session)
                fn-type $ Fn (Map Tag app.schema/DataValue)
                  -> $ Map Tag app.schema/DataValue
                if (.some? maybe-user)
                  if
                    match
                      try-decode-map-as
                        .unwrap-or
                          get (unwrap-user maybe-user) :password
                          , |unknown
                        , String
                      (:ok digest)
                        = (md5 password) digest
                      (:err _) false
                    assoc session :user-id $ .unwrap-or
                      get (unwrap-user maybe-user) :id
                      , |unknown
                    let
                        messages $ decode-map-as
                          .unwrap-or (get session :messages) ({})
                          Map String app.schema/DataValue
                        msg $ assert-type
                          {} (:id op-id)
                            :text $ str "|Wrong password for " username
                          Map Tag app.schema/DataValue
                      assoc session :messages $ assoc messages op-id msg
                  let
                      messages $ decode-map-as
                        .unwrap-or (get session :messages) ({})
                        Map String app.schema/DataValue
                      msg $ assert-type
                        {} (:id op-id)
                          :text $ str "|No user named: " username
                        Map Tag app.schema/DataValue
                    assoc session :messages $ assoc messages op-id msg
          :examples $ []
          :schema $ quote $ Fn (Map Tag app.schema/DataValue) app.schema/Credentials Number String Number
            -> $ Map Tag app.schema/DataValue
        'log-out $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn log-out (db session-id)
            app.schema/update-session db session-id $ fn (session)
              fn-type $ Fn (Map Tag app.schema/DataValue)
                -> $ Map Tag app.schema/DataValue
              assoc session :user-id None
          :examples $ []
          :schema $ quote $ Fn (Map Tag app.schema/DataValue) Number
            -> $ Map Tag app.schema/DataValue
        'sign-up $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn sign-up (db op-data sid op-id op-time)
            let
                username $ :username op-data
                password $ :password op-data
                users $ as-users $ .unwrap-or (get db :users) ({})
                maybe-user $ find
                  map (map-entries users)
                    fn (entry) (:value entry)
                  fn (user)
                    match
                      try-decode-map-as
                        .unwrap-or (get user :name) |unknown
                        , String
                      (:ok name) (= username name)
                      (:err _) false
              if (.some? maybe-user)
                app.schema/update-session db sid $ fn (session)
                  fn-type $ Fn (Map Tag app.schema/DataValue)
                    -> $ Map Tag app.schema/DataValue
                  let
                      messages $ decode-map-as
                        .unwrap-or (get session :messages) ({})
                        Map String app.schema/DataValue
                      msg $ assert-type
                        {} (:id op-id)
                          :text $ str "|Name is taken: " username
                        Map Tag app.schema/DataValue
                    assoc session :messages $ assoc messages op-id msg
                let
                    new-user $ assert-type
                      {} (:id op-id) (:name username) (:nickname username)
                        :password $ md5 password
                        :avatar None
                      Map Tag app.schema/DataValue
                    db-with-session $ app.schema/update-session db sid $ fn (session)
                      fn-type $ Fn (Map Tag app.schema/DataValue)
                        -> $ Map Tag app.schema/DataValue
                      assoc session :user-id op-id
                  assoc db-with-session :users $ assoc users op-id new-user
          :examples $ []
          :schema $ quote $ Fn (Map Tag app.schema/DataValue) app.schema/Credentials Number String Number
            -> $ Map Tag app.schema/DataValue
        'unwrap-user $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn unwrap-user (value)
            match value
              (:some v) v
              (:none)
                assert-type ({}) (Map Tag V)
          :examples $ []
          :schema $ quote $ Fn
            Option $ Map Tag V
            -> $ Map Tag V
            :generics V
          :tests $ [] $ %{} 'TestEntry (:name |preserves-user-or-empty)
            :code $ quote $ do
              assert=
                {} (:name |alice) (:extra |keep)
                unwrap-user $ Some $ {} (:name |alice) (:extra |keep)
              assert= ({})
                unwrap-user $ assert-type None $ Option (Map Tag String)
            :tags $ #{} :unit
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.updater.user
          :require $ calcit.std.hash :refer $ md5
