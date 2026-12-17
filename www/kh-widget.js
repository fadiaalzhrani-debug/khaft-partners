/* جسر ويدجت المالك وروابط الإشعارات (2026-12-17). يشتغل داخل تطبيق الآيفون فقط، وغيره ما يسوي شي.
   الرمز يطلع من khafet_widget_token للمالك وحده وينحفظ في Keychain مشترك مع الويدجت */
(function(){
  var C=window.Capacitor, native=!!(C&&C.isNativePlatform&&C.isNativePlatform()), ios=native&&C.getPlatform&&C.getPlatform()==='ios';
  var P=null, t=null, SB='https://zulogtqxbuqxmdmjpzqj.supabase.co', KEY='sb_publishable_ssggqTzT4GG4sreXV1LObQ_C3yiYhaG';
  // الجسر الأصلي ما فيه registerPlugin إلا مع مكتبة الويب، والإضافات موجودة في Plugins
  function plug(n){ try{ if(typeof C.registerPlugin==='function') return C.registerPlugin(n); }catch(e){} return (C.Plugins&&C.Plugins[n])||null; }
  if(ios) P=plug('KhafetWidget');
  var page=location.pathname.split('/').pop()||'index.html';
  function go(link){
    link=String(link||''); if(!link) return;
    if(link.indexOf('complaints')===0){ var ref=(link.split(':')[1]||'').replace(/[^a-z0-9]/gi,''); if(page==='shakawa.html'){ if(ref&&window.openRef) window.openRef(ref); } else location.href='shakawa.html'+(ref?'#'+ref:''); }
    else if(link==='today'&&page!=='admin.html') location.href='admin.html';
  }
  function take(){ if(P) P.take().then(function(r){ go(r&&r.link); }).catch(function(){}); }
  if(P){ try{ P.addListener('link',take); }catch(e){} take(); }
  // إشعار وصل وصفحة البداية تتحول (index.html)
  try{ var kept=sessionStorage.getItem('kh_link'); if(kept){ sessionStorage.removeItem('kh_link'); go(kept); } }catch(e){}
  // الضغط على الإشعار
  if(native) try{ var PN=plug('PushNotifications'); if(PN) PN.addListener('pushNotificationActionPerformed',function(e){ var d=(e&&e.notification&&e.notification.data)||{}; go(d.link); }); }catch(e){}
  window.KhWidget={
    owner:null,
    init:function(sb){ var me=this;
      sb.rpc('khafet_owner_count').then(function(r){ if(!r.error){ me.owner=r.data; if(r.data!=null&&typeof window.khOwnerReady==='function') window.khOwnerReady(r.data); } },function(){});
      if(P) P.state().then(function(s){ if(!s||!s.supported) return; if(s.hasToken){ P.reload().catch(function(){}); return; }
        sb.rpc('khafet_widget_token').then(function(r){ if(!r||!r.data) return; var d={token:r.data,url:SB,key:KEY}; P.save(d).catch(function(){ setTimeout(function(){ P.save(d).catch(function(){}); },2000); }); },function(){}); }).catch(function(){}); },
    off:function(sb){ this.owner=null; if(!P) return Promise.resolve(); return P.clear().then(function(r){ if(r&&r.token&&sb) return sb.rpc('khafet_widget_off',{p_token:r.token}); }).catch(function(){}); },
    reload:function(){ if(!P) return; clearTimeout(t); t=setTimeout(function(){ P.reload().catch(function(){}); },1500); }
  };
})();
